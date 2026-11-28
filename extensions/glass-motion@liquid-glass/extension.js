// Glass Motion (liquid-glass-project, Stage 32)
//
// One motion system for window open, close, maximize, unmaximize and tiling.
//
// Cinnamon 6.6.9 animates these in windowManager.js with 120 ms EASE_OUT_QUAD tweens, and it animates a size change
// by *scaling* the new window from the old size, which stretches its contents whenever the aspect ratio changes.
// This extension replaces three of Cinnamon's handlers on global.window_manager ('map', 'destroy', 'size-changed').
// They are not removed: they are blocked while this extension is enabled and unblocked on disable. Everything that is
// not animation is Cinnamon's own code, called as is: parent dimming, sounds, the _mapping/_destroying/_resizing sets,
// _prepareAnimationInfo() (the 'size-change' handler, untouched) and the *Done() finishers that Cinnamon's
// 'kill-window-effects' handler relies on. Blur Cinnamon wraps Main.wm._sizeChangeWindowDone, so it is always called
// through Main.wm. Other map/close styles than "traditional" are passed to Cinnamon unchanged.
//
// Minimize and unminimize stay with Magic Lamp (CinnamonMagicLamp@klangman, patched), which uses the same curve family.

const Main = imports.ui.main;
const Meta = imports.gi.Meta;
const Clutter = imports.gi.Clutter;
const GObject = imports.gi.GObject;
const GLib = imports.gi.GLib;

// ---- motion tokens --------------------------------------------------------------------------------------------
// cubic-bezier(x1, y1, x2, y2) as a function of x in 0..1 (Newton steps, bisection fallback)
function bezier(x1, y1, x2, y2) {
    const cx = 3 * x1, bx = 3 * (x2 - x1) - cx, ax = 1 - cx - bx;
    const cy = 3 * y1, by = 3 * (y2 - y1) - cy, ay = 1 - cy - by;
    const X = t => ((ax * t + bx) * t + cx) * t;
    const Y = t => ((ay * t + by) * t + cy) * t;
    const dX = t => (3 * ax * t + 2 * bx) * t + cx;
    return function (x) {
        if (x <= 0) return 0;
        if (x >= 1) return 1;
        let t = x;
        for (let i = 0; i < 6; i++) {
            const e = X(t) - x, d = dX(t);
            if (Math.abs(e) < 1e-5) return Y(t);
            if (Math.abs(d) < 1e-6) break;
            t -= e / d;
        }
        let lo = 0, hi = 1;
        t = x;
        for (let i = 0; i < 30; i++) {
            const v = X(t);
            if (Math.abs(v - x) < 1e-5) break;
            if (v < x) lo = t; else hi = t;
            t = (lo + hi) / 2;
        }
        return Y(t);
    };
}
const smooth = q => (q <= 0 ? 0 : q >= 1 ? 1 : q * q * (3 - 2 * q));

const CURVE = {
    geometry: bezier(0.20, 0.00, 0.00, 1.00),   // maximize / unmaximize / tile: firm start, long soft settle, no overshoot
    enter:    bezier(0.05, 0.70, 0.10, 1.00),   // open: decelerates into place
    fadeIn:   bezier(0.00, 0.00, 0.20, 1.00),
    exit:     bezier(0.30, 0.00, 0.80, 0.15),   // close: accelerates away
    fadeOut:  bezier(0.40, 0.00, 1.00, 1.00),
};
const MS = { geometry: 270, enter: 220, enterFade: 150, exit: 180 };
const SCALE = { enter: 0.94, enterDialog: 0.97, exit: 0.95, exitDialog: 0.97 };

const T_NORMAL = Meta.WindowType.NORMAL;
const T_DIALOG = Meta.WindowType.DIALOG;
const T_MODAL = Meta.WindowType.MODAL_DIALOG;

// ---- frame driver ---------------------------------------------------------------------------------------------
function speed() {
    const m = Main.wm.window_effect_multiplier;   // Cinnamon's slow / normal / fast setting (1.4 / 1 / 0.6)
    const slow = Main.wm.__lgMotionSlow || 1;     // test hook: slow motion for frame captures (scripts/test-stage32.sh)
    return ((typeof m === 'number' && m > 0) ? m : 1) * slow;
}

// Calls fn(progress) every frame for `duration` ms, then done() exactly once (also when stopped early).
//
// The clock starts at the first frame that is actually delivered, not when the signal arrives. Measured on this
// machine (reports/probe-genie-cost.txt): after a new window maps, the main loop is busy for ~150 ms (the dock, Rounded
// Corners, Blur and others set the window up), no frame is drawn, and a wall-clock timeline was already at 99.7 % when
// the first frame appeared, so the window simply popped in. The Clutter timeline is only used as the frame ticker.
function run(actor, duration, fn, done) {
    stop(actor);
    duration = Math.max(1, Math.round(duration));
    const tl = new Clutter.Timeline({ duration: duration * 4 + 1000 });   // ticker; ends early through finish()
    const st = { finished: false, t0: 0 };
    const finish = () => {
        if (st.finished) return;
        st.finished = true;
        try { tl.disconnect(st.frameId); tl.disconnect(st.compId); } catch (e) {}
        try { tl.stop(); } catch (e) {}
        try { actor.disconnect(st.destroyId); } catch (e) {}
        if (actor.__lgMotion === st) delete actor.__lgMotion;
        try { done(); } catch (e) { global.logError('glass-motion done: ' + e); }
    };
    st.finish = finish;
    actor.__lgMotion = st;
    st.destroyId = actor.connect('destroy', finish);
    st.frameId = tl.connect('new-frame', () => {
        const now = GLib.get_monotonic_time() / 1000;
        if (!st.t0) st.t0 = now;
        const p = Math.min(1, (now - st.t0) / duration);
        try { fn(p); } catch (e) { global.logError('glass-motion frame: ' + e); finish(); return; }
        if (p >= 1) finish();
    });
    st.compId = tl.connect('completed', () => { try { fn(1); } catch (e) {} finish(); });
    fn(0);
    tl.start();
}

function stop(actor) {
    if (actor && actor.__lgMotion) actor.__lgMotion.finish();
}

// ---- E. open ----------------------------------------------------------------------------------------------------
function mapWindow(cinnamonwm, actor) {
    const wm = Main.wm;
    if (wm.desktop_effects_map_type !== 'traditional')
        return wm._mapWindow(cinnamonwm, actor);

    // Cinnamon 6.6.9 _mapWindow() bookkeeping, unchanged
    actor._windowType = actor.meta_window.get_window_type();
    actor._notifyWindowTypeSignalId =
        actor.meta_window.connect('notify::window-type', () => {
            let type = actor.meta_window.get_window_type();
            if (type === actor._windowType)
                return;
            if (type === T_MODAL || actor._windowType === T_MODAL) {
                let parent = actor.get_meta_window().get_transient_for();
                if (parent)
                    wm._checkDimming(parent);
            }
            actor._windowType = type;
        });
    actor.meta_window.connect('unmanaged', window => {
        let parent = window.get_transient_for();
        if (parent)
            wm._checkDimming(parent);
    });
    if (actor._windowType === T_NORMAL)
        Main.soundManager.play('map');
    if (actor.meta_window.is_attached_dialog())
        wm._checkDimming(actor.get_meta_window().get_transient_for());
    if (!wm._shouldAnimate(actor) || wm.desktop_effects_map_type == "none") {
        cinnamonwm.completed_map(actor);
        return;
    }

    // Animation: scale up from 94 % while fading in faster than it grows, so it is readable at once
    wm._mapping.add(actor);
    const s0 = actor._windowType === T_NORMAL ? SCALE.enter : SCALE.enterDialog;
    const D = MS.enter * speed(), F = MS.enterFade * speed();
    actor.set_pivot_point(0.5, 0.5);
    actor.set_scale(s0, s0);
    actor.opacity = 0;
    actor.show();
    run(actor, D, p => {
        const s = s0 + (1 - s0) * CURVE.enter(p);
        actor.set_scale(s, s);
        actor.opacity = Math.round(255 * CURVE.fadeIn(Math.min(1, p * D / F)));
    }, () => wm._mapWindowDone(cinnamonwm, actor));
}

// ---- E. close ---------------------------------------------------------------------------------------------------
function destroyWindow(cinnamonwm, actor) {
    const wm = Main.wm;
    if (wm.desktop_effects_close_type !== 'traditional')
        return wm._destroyWindow(cinnamonwm, actor);

    // Cinnamon 6.6.9 _destroyWindow() bookkeeping, unchanged
    let window = actor.meta_window;
    if (actor._notifyWindowTypeSignalId > 0) {
        window.disconnect(actor._notifyWindowTypeSignalId);
        actor._notifyWindowTypeSignalId = 0;
    }
    if (window._dimmed)
        wm._dimmedWindows = wm._dimmedWindows.filter(win => win != window);
    if (actor.meta_window.window_type === T_NORMAL)
        Main.soundManager.play('close');
    if (window.is_attached_dialog())
        wm._checkDimming(window.get_transient_for(), window);
    if (window.minimized) {
        cinnamonwm.completed_destroy(actor);
        return;
    }
    if (!wm._shouldAnimate(actor, [T_NORMAL, T_DIALOG, T_MODAL]) || wm.desktop_effects_close_type === "none") {
        cinnamonwm.completed_destroy(actor);
        return;
    }

    wm._destroying.add(actor);
    const type = window.window_type;
    if (type !== T_NORMAL && type !== T_DIALOG && type !== T_MODAL) {
        wm._destroyWindowDone(cinnamonwm, actor);
        return;
    }
    actor.set_pivot_point(0.5, 0.5);
    if (window.is_attached_dialog()) {
        let parent = window.get_transient_for();
        actor._parentDestroyId = parent.connect('unmanaged', () => stop(actor));
    }
    // Animation: shrinks a little and accelerates away; the fade reaches 0 exactly at the end
    const s1 = type === T_NORMAL ? SCALE.exit : SCALE.exitDialog;
    run(actor, MS.exit * speed(), p => {
        const s = 1 - (1 - s1) * CURVE.exit(p);
        actor.set_scale(s, s);
        actor.opacity = Math.round(255 * (1 - CURVE.fadeOut(p)));
    }, () => wm._destroyWindowDone(cinnamonwm, actor));
}

// ---- C/D. maximize, unmaximize, tile ----------------------------------------------------------------------------
// The window is not scaled. Its visible rectangle R morphs from the old frame to the new one: the new contents are
// moved with R's corner and clipped to R's size (like a very fast live resize, so nothing is stretched), and the old
// contents (Cinnamon's clone) ride on top, clipped the same way, and fade out early.
function sizeChangedWindow(cinnamonwm, actor) {
    const wm = Main.wm;
    if (!actor.__animationInfo)
        return;
    // Muffin emits 'size-changed' several times for one maximize (each time the app commits a buffer at the new
    // size), so a morph that is already running must simply carry on, as in Cinnamon. (A first version stopped it
    // here and every morph ended after one frame: reports/probe-size-change.txt.)
    if (wm._resizing.has(actor))
        return;

    const clone = actor.__animationInfo.clone;
    const src = actor.__animationInfo.oldRect;
    const win = actor.meta_window;
    const dst = win.get_frame_rect();

    wm._resizePending.delete(actor);
    wm._resizing.add(actor);

    // Dragging a maximized window off the top: follow the pointer, no morph.
    let grab = 0;
    try { grab = global.display.get_grab_op(); } catch (e) {}
    if (grab !== 0 || src.width <= 0 || src.height <= 0 || dst.width <= 0 || dst.height <= 0) {
        cinnamonwm.completed_size_change(actor);
        wm._sizeChangeWindowDone(cinnamonwm, actor);
        return;
    }

    Main.uiGroup.add_child(clone);
    let cloneAlive = true;
    const cloneId = clone.connect('destroy', () => { cloneAlive = false; });

    // Frame position inside the window actor (client-side shadows / invisible borders). Read every frame: when the
    // signal arrives the app has often not yet sent its buffer at the new size, so the margins are still the old
    // ones (a maximized CSD window has none, a normal one 45x29 px here).
    const margins = () => {
        const f = win.get_frame_rect(), b = win.get_buffer_rect();
        return [f.x - b.x, f.y - b.y];
    };
    const grow = dst.width * dst.height >= src.width * src.height;
    // Old contents fade window (share of the time). Shrinking first used 0.10-0.70, and the slow-motion capture
    // (screenshots/motion32-unmax-grid.png) showed the two layouts ghosting over each other mid-way; both
    // directions now fade the old contents out in the first 40 %, while R is still moving fast.
    const [f0, f1] = grow ? [0.0, 0.40] : [0.0, 0.40];

    run(actor, MS.geometry * speed(), p => {
        const e = CURVE.geometry(p);
        const rx = src.x + (dst.x - src.x) * e, ry = src.y + (dst.y - src.y) * e;
        const rw = src.width + (dst.width - src.width) * e, rh = src.height + (dst.height - src.height) * e;
        const [offX, offY] = margins();
        actor.translation_x = Math.round(rx - dst.x);
        actor.translation_y = Math.round(ry - dst.y);
        actor.set_clip(offX, offY, Math.round(rw), Math.round(rh));
        if (cloneAlive) {
            clone.set_position(Math.round(rx), Math.round(ry));
            clone.set_clip(0, 0, Math.round(Math.min(rw, src.width)), Math.round(Math.min(rh, src.height)));
            clone.opacity = Math.round(255 * (1 - smooth((p - f0) / (f1 - f0))));
        }
    }, () => {
        try { actor.remove_clip(); } catch (e) {}
        actor.translation_x = 0;
        actor.translation_y = 0;
        if (cloneAlive) { try { clone.disconnect(cloneId); } catch (e) {} }
        wm._sizeChangeWindowDone(cinnamonwm, actor);   // through Main.wm: Blur Cinnamon re-syncs its clips here
    });

    // Unfreeze now, like Cinnamon: the new contents must arrive while the animation runs.
    cinnamonwm.completed_size_change(actor);
}

// ---- wiring ------------------------------------------------------------------------------------------------------
const REPLACED = [
    ['map', mapWindow],
    ['destroy', destroyWindow],
    ['size-changed', sizeChangedWindow],
];
let ours = [];

// If something fails, never leave a window waiting for a completion: finish it the way Cinnamon would.
function guard(signal, fn, cinnamonwm, actor) {
    try {
        fn(cinnamonwm, actor);
    } catch (e) {
        global.logError(`glass-motion ${signal}: ${e}\n${e.stack}`);
        const wm = Main.wm;
        try {
            stop(actor);
            if (signal === 'map') {
                if (wm._mapping.has(actor)) wm._mapWindowDone(cinnamonwm, actor);
                else cinnamonwm.completed_map(actor);
            } else if (signal === 'destroy') {
                if (wm._destroying.has(actor)) wm._destroyWindowDone(cinnamonwm, actor);
                else cinnamonwm.completed_destroy(actor);
            } else {
                wm._sizeChangeWindowDone(cinnamonwm, actor);
            }
        } catch (e2) {
            global.logError('glass-motion fallback: ' + e2);
        }
    }
}

function unblockCinnamon() {
    // Kept on Main.wm (not in this module) so a reload after an unclean disable still unblocks exactly once.
    for (const id of (Main.wm.__lgMotionBlocked || [])) {
        try { GObject.signal_handler_unblock(global.window_manager, id); } catch (e) {}
    }
    Main.wm.__lgMotionBlocked = null;
}

function init(metadata) {}

function enable() {
    unblockCinnamon();
    const blocked = [];
    for (const [signal, fn] of REPLACED) {
        // Cinnamon's WindowManager connects these in its constructor, before any extension: it is the first handler.
        const id = GObject.signal_handler_find(global.window_manager, { signalId: signal });
        ours.push(global.window_manager.connect(signal, (cinnamonwm, actor) => guard(signal, fn, cinnamonwm, actor)));
        if (id) {
            GObject.signal_handler_block(global.window_manager, id);
            blocked.push(id);
        }
    }
    Main.wm.__lgMotionBlocked = blocked;
    // After Cinnamon's own kill handler: also stop our frame drivers and drop clips.
    ours.push(global.window_manager.connect('kill-window-effects', (cinnamonwm, actor) => stop(actor)));
}

function disable() {
    global.get_window_actors().forEach(a => stop(a));
    for (const id of ours) {
        try { global.window_manager.disconnect(id); } catch (e) {}
    }
    ours = [];
    unblockCinnamon();
}
