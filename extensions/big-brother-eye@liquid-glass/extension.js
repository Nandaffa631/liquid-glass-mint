// Big Brother Eye (liquid-glass-project)
//
// Replaces the menu button's static eye icon with a drawn, living eye:
//   - the pupil follows the pointer anywhere on the screen;
//   - it blinks at random intervals (sometimes twice);
//   - when the pointer stops moving it sweeps left and right like a surveillance camera;
//     when the pointer moves again it blinks once, then smoothly looks at it (no snap);
//   - the pupil dilates when the pointer comes near, and the eye narrows when you hover it;
//   - clicking it gives an angry glare matching the sketch: a red-hot eye narrowing
//     symmetrically, the upper lid dipping in the center towards the pupil (angry V/brow)
//     while the outer corners stay higher, the lower lid rising, a small round pupil, and
//     two long curved lash strokes sweeping up/out from each outer corner plus a short
//     crease above the upper lid near each corner; no whole-eye tilt - and it holds that
//     glare for as long as the menu stays open, then relaxes smoothly. The angry part reads
//     as human-made hand-drawn ink: six lash strokes are NOT mirrored and each has its own
//     constant tiny length/angle/lift, attach-point, curve and weight variation (nothing
//     random, nothing per frame), crease strokes wobble slightly, ink passes taper a hair,
//     and at full glare the contour has a hair of static asymmetry - all inside the 16 box;
//   - tooltip: BIG BROTHER IS WATCHING YOU.
// Drawn with Cairo in the panel's text colour, so it follows light/dark like the symbolic icon did.
// The menu applet's own icon is kept and put back on disable.
//
// Motion is time-based, not tick-based: the hover squint and the pupil ease with a time constant,
// so they look the same whether the timer runs at 60 fps or at the idle rate. Blinks and the angry
// glare use smoothstep envelopes instead of linear ramps.
//
// Cost: one short timer; 60 fps only while something moves (squint, blink, pupil travel, glare),
// 12 fps otherwise, and the drawing is skipped when nothing changed.

const St = imports.gi.St;
const GLib = imports.gi.GLib;
const Clutter = imports.gi.Clutter;
const Main = imports.ui.main;
const AppletManager = imports.ui.appletManager;
const Tooltips = imports.ui.tooltips;

const MENU_UUID = 'menu@cinnamon.org';
const TOOLTIP = 'BIG BROTHER IS WATCHING YOU';
const FAST_MS = 16, SLOW_MS = 85;
const IDLE_SWEEP_MS = 6000;     // pointer still this long -> surveillance sweep
const SWEEP_MS = 8200, REST_MS = 14000;   // one slow look left-right-left, then a still stare, repeated
const NEAR_PX = 110;            // pointer this close -> pupil dilates
const HOVER_OPEN = 0.55;        // lid opening while hovered
const PUPIL_TAU = 70;           // ms, pupil easing
const LID_TAU = 125;            // ms, hover squint easing
const ANGRY_ATTACK = 180;       // ms, ease into the glare (lid, brow, tint, pupil together)
const ANGRY_HOLD = 300;         // ms a plain press keeps the glare before releasing
const ANGRY_RELEASE = 300;      // ms, ease back out; a menu close starts the same release
const ANGRY_OPEN = 0.32;        // lid opening at full glare: a symmetric squint (~0.30-0.35), never the closed-lid line
const ANGRY_DIP = 1.9;          // upper-lid center dips this far towards the pupil at full glare (sketch angry V/brow)
const ANGRY_PUPIL_SHRINK = 0.2; // pupil drawn ~0.8x at full glare; stays round
const LASH_FADE_IN = 0.35;      // glare level where the corner lashes begin to fade in
const ANGRY_PUPIL_TAU = 45;     // ms, pupil easing at full glare
// GameMode writes this while the gaming profile is on (glass-profile gaming). The sketch's
// "Game detected" face is a bored, half-lidded eye that looks left and right every 30 s.
const GAMING_STATE = GLib.get_home_dir() + '/.local/state/glass-profile/saved';
const LAZY_OPEN = 0.52;         // lid opening of the bored eye
const LAZY_TAU = 480;           // ms, ease in/out of the bored face
const LAZY_LOOK_MS = 30000;     // one left-right glance per 30 s
const LAZY_SWEEP_MS = 6500;     // the glance itself
const ACTIVE_PX = 170;          // net pointer travel over ACTIVE_WINDOW -> "actively moving"
const ACTIVE_WINDOW = 1300;     // ms
const WAKE_MS = 8000;           // stay alert this long after real pointer movement

let applet = null, box = null, area = null, savedIcon = null, savedTooltip = null;
let timerId = 0, repaintId = 0;
let menuObj = null, menuSignalId = 0;
let tip = null;                 // applet tooltip, patched for the glass pop-in/out animation
let st = null;

function rnd(a, b) { return a + Math.random() * (b - a); }

function now() { return GLib.get_monotonic_time() / 1000; }

function clamp01(x) { return x < 0 ? 0 : x > 1 ? 1 : x; }

// 0 -> 0, 1 -> 1, with zero slope at both ends: no visible start/stop on the lids.
function smooth(x) { x = clamp01(x); return x * x * (3 - 2 * x); }

function newState() {
    let t = now();
    return {
        px: 0, py: 0,           // pupil offset, 16-unit design space
        baseOpen: 1,            // lid opening target, eased (hover squint lives here)
        open: 1,                // final opening incl. blink / glare
        pupil: 1.5,             // pupil radius
        tilt: 0,                // glare mix 0..1 (name kept; no whole-eye tilt anymore)
        hovered: false,
        lastPointer: [-1, -1], lastMove: t,
        nextBlink: t + rnd(2500, 6000), blinkT0: 0, blinks: 0,
        sweeping: false,        // idle/surveillance mode: not tracking the pointer
        resumeLook: false,      // resume blink in progress; hold the pupil until it ends
        glare: 0,               // 0 normal .. 1 full angry glare
        glareFrom: 0, glareTo: 0, glareT0: 0, glareDur: 1,
        holdUntil: 0,           // end of the short hold after a press that did not open the menu
        menuOpen: false,        // menu is up: hold the glare at full
        menuHold: false,        // this glare came from a press that may open the menu
        // "Game detected": a bored, half-lidded eye that looks left and right every 30 s and
        // snaps back to the watching eye when the menu opens or the pointer really moves.
        gaming: false, lazy: 0, lazyTarget: 0, lazyT0: t, wasLazy: false,
        nextGameCheck: t + 1200, wakeUntil: 0, track: [],
        lastTick: t,
        fg: [0.9, 0.9, 0.9, 1],
        drawn: '',
    };
}

function findApplet() {
    let list = AppletManager.getRunningInstancesForUuid(MENU_UUID) || [];
    return list.find(a => a && a._applet_icon_box && a.panel && a.panel.panelPosition === 0) || list[0] || null;
}

// The applet tooltip is a plain #Tooltip label. Patch just this instance so the glass capsule
// grows/fades in instead of popping, and fades away when the pointer leaves. Other tooltips
// (window list, other applets) are left untouched.
function patchTooltip() {
    if (!applet) return;
    let t = applet._applet_tooltip;
    if (!t || t === tip || !t._tooltip) return;
    unpatchTooltip();
    tip = t;
    t.show = function() {
        // Call the prototype, not a cached copy: BlurCinnamon may patch it after we load, and
        // its backdrop blur must still run underneath our pop-in animation.
        let r = Tooltips.PanelItemTooltip.prototype.show.apply(this, arguments);
        let a = this._tooltip;
        if (!a || a.is_finalized()) return r;
        let token = (this._lgToken || 0) + 1;
        this._lgToken = token;
        a.remove_all_transitions();
        a.set_pivot_point(0.5, 0.0);
        // With the BlurCinnamon tooltip blur on, the glass backdrop is a separate actor; fade it
        // too. The label is held transparent for a few frames because BlurCinnamon restores its
        // opacity once on the first redraw, which would cut a fade started immediately.
        let glass = (a.get_style() || '').indexOf('background-gradient') !== -1;
        if (glass) {
            tooltipBlurActors().forEach(b => {
                b.remove_all_transitions();
                b.set_opacity(0);
                b.ease({ opacity: 255, duration: 200, mode: Clutter.AnimationMode.EASE_OUT_CUBIC });
            });
            a.set_opacity(0);
            a.set_scale(1, 1);
            a.set_translation(0, 0, 0);
            let held = 0;
            GLib.timeout_add(GLib.PRIORITY_DEFAULT, 16, () => {
                if (!tip || this._lgToken !== token || a.is_finalized()) return GLib.SOURCE_REMOVE;
                if (held < 2) { a.set_opacity(0); held++; return true; }
                a.ease({ opacity: 255, duration: 170, mode: Clutter.AnimationMode.EASE_OUT_CUBIC });
                return GLib.SOURCE_REMOVE;
            });
        } else {
            a.set_opacity(0);
            a.set_scale(0.92, 0.92);
            a.set_translation(0, -6, 0);
            a.ease({ opacity: 255, scale_x: 1, scale_y: 1, translation_y: 0,
                     duration: 200, mode: Clutter.AnimationMode.EASE_OUT_CUBIC });
        }
        return r;
    };
    t.hide = function() {
        let a = this._tooltip;
        if (!a || a.is_finalized() || !a.visible) return Tooltips.Tooltip.prototype.hide.apply(this, arguments);
        this._lgToken = (this._lgToken || 0) + 1;
        tooltipBlurActors().forEach(b => {
            if (!b.visible) return;
            b.remove_all_transitions();
            b.ease({ opacity: 0, duration: 130, mode: Clutter.AnimationMode.EASE_IN_QUAD });
        });
        a.remove_all_transitions();
        a.ease({ opacity: 0, duration: 130, mode: Clutter.AnimationMode.EASE_IN_QUAD,
                 onComplete: () => {
                     Tooltips.Tooltip.prototype.hide.call(this);
                     // The backdrop actor is shared by every tooltip; leave it ready for the next one.
                     tooltipBlurActors().forEach(b => { b.remove_all_transitions(); b.set_opacity(255); });
                 } });
    };
}

// The BlurCinnamon backdrop actors live in the overlay group and carry this tag.
function tooltipBlurActors() {
    let out = [];
    try {
        global.overlay_group.get_children().forEach(c => {
            if (c && c._blurCinnamonName === 'Tooltips') out.push(c);
        });
    } catch (e) {}
    return out;
}

function unpatchTooltip() {
    if (!tip) return;
    try {
        let a = tip._tooltip;
        if (a && !a.is_finalized()) {
            a.remove_all_transitions();
            a.set_opacity(255);
            a.set_scale(1, 1);
            a.set_translation(0, 0, 0);
        }
    } catch (e) {}
    try {
        tooltipBlurActors().forEach(b => { b.remove_all_transitions(); b.set_opacity(255); });
    } catch (e) {}
    // Drop our instance overrides so the tooltip falls back to whatever the prototype chain
    // currently has (BlurCinnamon's or the stock Cinnamon methods).
    delete tip.show;
    delete tip.hide;
    tip = null;
}

// Put our drawing area in the icon box (again, if the menu applet re-set its icon).
function hook() {
    if (!applet || !applet._applet_icon_box) {
        if (applet) unhookMenu();
        applet = findApplet();
        if (!applet || !applet._applet_icon_box) return false;
        savedTooltip = applet._applet_tooltip_text;
        applet.set_applet_tooltip(TOOLTIP);
    }
    patchTooltip();
    if (!menuSignalId && applet.menu) {
        try {
            menuObj = applet.menu;
            menuSignalId = menuObj.connect('open-state-changed', onMenuOpenChanged);
        } catch (e) { menuObj = null; menuSignalId = 0; }
    }
    box = applet._applet_icon_box;
    let child = box.get_child();
    if (child === area && area) return true;
    if (child && child !== area) savedIcon = child;
    let size = 16;
    try { size = savedIcon && savedIcon.icon_size > 0 ? savedIcon.icon_size : 16; } catch (e) {}
    size = Math.round(size * global.ui_scale);
    if (!area) {
        // reactive: the eye itself gets the click first, then the event bubbles to the menu applet.
        // We never stop the event, so a click still opens the menu exactly as before.
        area = new St.DrawingArea({ style_class: 'applet-icon', reactive: true, track_hover: true,
                                    width: size, height: size });
        area.connect('button-press-event', onPress);
        repaintId = area.connect('repaint', draw);
        area.connect('destroy', () => { unhookMenu(); area = null; box = null; applet = null; repaintId = 0; });
    }
    area.set_size(size, size);
    box.set_child(area);
    return true;
}

function unhookMenu() {
    if (menuObj && menuSignalId) {
        try { menuObj.disconnect(menuSignalId); } catch (e) {}
    }
    menuObj = null;
    menuSignalId = 0;
}

// The menu stays open -> keep the glare at full. On close, ease back out from wherever the
// glare currently is. A press that does not open the menu just gets the short glare.
function onMenuOpenChanged(menu, isOpen) {
    if (!st) return;
    if (isOpen) {
        // Any way of opening the menu (click, Super, keyboard) makes the eye glare, not just a
        // press on the icon itself.
        if (st.menuOpen) return;
        st.menuOpen = true;
        st.blinkT0 = 0;
        st.resumeLook = false;
        st.nextBlink = now() + rnd(5000, 8000);
        if (st.glareTo !== 1) glareRamp(1, ANGRY_ATTACK);   // continues, never jumps
    } else {
        if (!st.menuOpen) return;
        st.menuOpen = false;
        st.menuHold = false;
        glareRamp(0, ANGRY_RELEASE);
        wake();
    }
}

function onPress(actor, event) {
    if (!st || event.get_button() !== 1) return false;
    // Only clicks on the eye, not on the rest of the menu applet's box.
    let [x, y] = event.get_coords();
    let [ex, ey] = area.get_transformed_position();
    let [ew, eh] = area.get_transformed_size();
    if (x < ex || y < ey || x > ex + ew || y > ey + eh) return false;
    triggerAngry();
    return false;                                    // let the menu applet open the menu
}

// Wake the animation now: the idle timer can be up to 85 ms away, which would swallow the
// 60 ms attack (or the start of the release when the menu closes).
function wake() {
    if (!timerId) return;
    GLib.source_remove(timerId);
    timerId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, FAST_MS, tick);
}

// One time-based envelope drives the lid, red tint and pupil together. Ramping from
// the current value means an interruption (the menu opening or closing mid-glare) never jumps.
function glareRamp(to, ms) {
    if (!st) return;
    st.glareFrom = st.glare;
    st.glareTo = to;
    st.glareT0 = now();
    st.glareDur = Math.max(1, ms);
}

// Start the glare: used by a real press and by the test hook, so both always behave the same.
function triggerAngry() {
    if (!st) return false;
    st.menuHold = true;                              // if this press opens the menu, hold it
    st.blinkT0 = 0;                                  // the glare replaces a pending blink
    st.resumeLook = false;                           // ...including a sweep-resume blink
    st.nextBlink = now() + rnd(5000, 8000);          // and no blink interrupts it
    st.holdUntil = now() + ANGRY_ATTACK + ANGRY_HOLD;
    glareRamp(1, ANGRY_ATTACK);
    wake();
    return true;
}

function fgColor() {
    try {
        let c = applet.actor.get_theme_node().get_foreground_color();
        return [c.red / 255, c.green / 255, c.blue / 255, c.alpha / 255];
    } catch (e) { return [0.9, 0.9, 0.9, 1]; }
}

// Eye outline (16-unit space), vertically squashed by the lid opening.
function almond(cr, o) {
    let h = 5 * o;
    cr.moveTo(0.8, 8);
    cr.curveTo(2.7, 8 - 0.66 * h, 5.2, 8 - h, 8, 8 - h);
    cr.curveTo(10.8, 8 - h, 13.3, 8 - 0.66 * h, 15.2, 8);
    cr.curveTo(13.3, 8 + 0.66 * h, 10.8, 8 + h, 8, 8 + h);
    cr.curveTo(5.2, 8 + h, 2.7, 8 + 0.66 * h, 0.8, 8);
    cr.closePath();
}

// Angry squint geometry (16-unit space), blended by `mix` (0 = plain almond, 1 = full glare).
// The eye narrows symmetrically (the caller passes a reduced `o`; see ANGRY_OPEN); on top of
// that the upper-lid center dips ANGRY_DIP towards the pupil - the sketch's angry V/brow -
// while the outer corners stay higher, and the lower lid rises with the symmetric narrowing.
// No rotation. mix = 0 reproduces almond() exactly.
// Hand-drawn feel (angry only): at full glare a HAIR of static asymmetry is added to a few
// control points, scaled by `mix`, with constant tiny offsets baked in - nothing random,
// nothing per frame. The shape still reads as the same eye: symmetric narrowing, angry-V
// dip, outer corners and corner points unchanged, inside the 16-unit box.
function eyeShape(cr, o, mix) {
    if (!(mix > 0)) { almond(cr, o); return; }
    let h = 5 * o;
    let top = 8 - h;
    let dip = ANGRY_DIP * mix;
    let j = mix;   // hair asymmetry scale: 0 at no glare, full at full glare
    cr.moveTo(0.8, 8);
    cr.curveTo(2.7 + 0.02 * j, 8 - 0.66 * h - 0.02 * j,
               5.2 + 0.03 * j, top + 0.02 * j,
               8, top + dip);                        // upper-left; center dips toward the pupil
    cr.curveTo(10.8 - 0.02 * j, top - 0.015 * j,
               13.3 - 0.02 * j, 8 - 0.66 * h + 0.02 * j,
               15.2, 8);                             // upper-right; outer corners stay higher
    cr.curveTo(13.3 + 0.02 * j, 8 + 0.66 * h - 0.01 * j,
               10.8 + 0.02 * j, 8 + h + 0.02 * j,
               8, 8 + h + 0.02 * j);                 // lower-right; lower lid rises
    cr.curveTo(5.2 - 0.02 * j, 8 + h - 0.02 * j,
               2.7 - 0.015 * j, 8 + 0.66 * h + 0.01 * j,
               0.8, 8);                              // lower-left
    cr.closePath();
}

// Angry corner lashes (16-unit space, drawn outside the clip; nothing rotates). Faded in by
// `mix`. Two long curved strokes per outer corner, attached at/just outside the corner and
// sweeping up/out, plus one shorter crease just above the upper lid near each corner. Kept
// inside the 16-unit box. Matches the sketch's angry frames.
//
// Hand-drawn ink (angry only): NOTHING is perfectly mirrored and nothing is random per
// frame. Each of the six strokes carries its own constant tiny variation baked into its
// coordinates: attach point nudged a hair, control points slightly off a clean curve
// (slight wobble; the short upper-lid crease most of all), a slight individual difference
// in length, angle and lift, and its own line weight. Two long + one short crease per outer
// corner are kept. Each stroke is drawn as two thin passes: a slightly heavier main pass
// plus a thinner re-trace with the tip pulled back a hair and nudged a hair (tapered ink).
// Same ink color; still legible at ~22 px; inside the 16-unit box.
function angryLashes(cr, mix, er, eg, eb, ea) {
    let a = smooth(clamp01((mix - LASH_FADE_IN) / (1 - LASH_FADE_IN))) * ea;
    if (a <= 0.001) return;
    // [x0, y0, c1x, c1y, c2x, c2y, x1, y1, width]; NOT mirrored across the vertical center.
    // Left outer corner ~ (0.8, 8); right outer corner ~ (15.2, 8).
    let s = [
        // left: long outer sweep, up + out
        [0.78, 8.05,  0.30, 6.82,  0.24, 5.32,  0.56, 4.18,  0.72],
        // left: steeper second long lash
        [0.82, 7.94,  0.52, 6.50,  0.56, 5.18,  1.02, 4.14,  0.74],
        // left: short crease above the upper lid, slightly wobbly
        [1.52, 6.62,  1.70, 6.05,  1.92, 5.94,  2.10, 6.18,  0.62],
        // right: long outer sweep, up + out (hand-varied, not a mirror)
        [15.22, 8.02, 15.70, 6.86, 15.76, 5.34, 15.44, 4.24, 0.70],
        // right: steeper second long lash (hand-varied, not a mirror)
        [15.16, 7.97, 15.48, 6.50, 15.42, 5.14, 14.96, 4.08, 0.68],
        // right: short crease above the upper lid, slightly wobbly (not a mirror)
        [14.48, 6.58, 13.28, 6.02, 13.10, 5.98, 12.88, 6.24, 0.64]
    ];
    cr.newPath();
    cr.setLineCap(1);   // ROUND
    for (let i = 0; i < s.length; i++) {
        let p = s[i];
        let w = p[8];
        // tiny deterministic re-trace nudge for the second thin pass
        let ox = (i % 2 === 0) ? -0.02 : 0.02;
        let oy = (i % 3 === 0) ? 0.02 : -0.02;
        // pull the tip back a hair for a tapered end
        let tx = p[6] - p[4], ty = p[7] - p[5];
        let tl = Math.hypot(tx, ty) || 1;
        let ex = p[6] - (tx / tl) * 0.13, ey = p[7] - (ty / tl) * 0.13;
        // main pass
        cr.setSourceRGBA(er, eg, eb, a);
        cr.setLineWidth(w);
        cr.moveTo(p[0], p[1]);
        cr.curveTo(p[2], p[3], p[4], p[5], p[6], p[7]);
        cr.stroke();
        // second thin pass: thinner, tip pulled back, nudged a hair
        cr.setSourceRGBA(er, eg, eb, a);
        cr.setLineWidth(w * 0.5);
        cr.moveTo(p[0] + ox, p[1] + oy);
        cr.curveTo(p[2] + ox, p[3] + oy, p[4] + ox, p[5] + oy, ex + ox, ey + oy);
        cr.stroke();
    }
}

function draw(a) {
    let cr = a.get_context();
    let [w, h] = a.get_surface_size();
    let s = Math.min(w, h) / 16;
    cr.save();
    cr.translate((w - 16 * s) / 2, (h - 16 * s) / 2);
    cr.scale(s, s);
    let [r, g, b, al] = st.fg || fgColor();
    // 0 = normal, 1 = full angry glare. Blend towards red instead of switching to it so
    // the attack, the release and a menu hold all stay smooth.
    let mix = clamp01(st.glare !== undefined ? st.glare : st.tilt);
    let er = r + (1.00 - r) * mix, eg = g + (0.16 - g) * mix, eb = b + (0.06 - b) * mix;
    let ea = al + (Math.max(al, 0.95) - al) * mix;
    cr.setSourceRGBA(er, eg, eb, ea);
    if (st.open < 0.14) {
        // closed: a lid line with a slight downward curve
        cr.setLineWidth(1.5);
        cr.setLineCap(1);   // ROUND
        cr.moveTo(1.4, 8);
        cr.curveTo(5, 9.6, 11, 9.6, 14.6, 8);
        cr.stroke();
    } else {
        cr.save();
        // No whole-eye rotation/tilt: the angry shape is symmetric; narrowing comes from
        // the reduced lid opening (see ANGRY_OPEN) plus the angry upper-lid dip in eyeShape.
        if (mix > 0.02) {
            // hot halo, so the glare reads as a glow rather than recoloured panel text
            eyeShape(cr, st.open, mix);
            cr.setSourceRGBA(er, eg, eb, 0.40 * ea * mix);
            cr.setLineWidth(1.6);
            cr.stroke();
            cr.newPath();
        }
        eyeShape(cr, st.open, mix);
        cr.clip();
        cr.setSourceRGBA(er, eg, eb, ea);
        cr.paint();                                     // the eye white
        // The normal ring and pupil are always drawn underneath, so the angry overlay can
        // simply fade in and out without a colour pop at the ends of the glare.
        let cx = 8 + st.px, cy = 8 + st.py;
        // ~0.8x at full glare; the pupil stays round, tracks px/py, and is partly covered
        // by the narrowed lids (clip follows eyeShape).
        let pupilR = st.pupil * (1 - ANGRY_PUPIL_SHRINK * mix);
        cr.setOperator(0);                              // CLEAR: cut the iris ring
        cr.arc(cx, cy, 3.1, 0, 2 * Math.PI);
        cr.fill();
        cr.setOperator(2);                              // OVER
        if (mix > 0.02) {
            // angry: a deep-red round iris under the pupil (no slit)
            cr.setSourceRGBA(0.34 * er, 0.05, 0.03, ea * mix);
            cr.arc(cx, cy, 3.1, 0, 2 * Math.PI);
            cr.fill();
        }
        cr.setSourceRGBA(r, g, b, al);                  // the pupil: round, on top
        cr.arc(cx, cy, pupilR, 0, 2 * Math.PI);
        cr.fill();
        cr.restore();                                   // back to the 16-unit space, unclipped
        // Angry corner lashes fade in with glare; drawn outside the clip, nothing rotates.
        angryLashes(cr, mix, er, eg, eb, ea);
    }
    cr.restore();
    cr.$dispose();
}

function tick() {
    timerId = 0;
    try {
        return step();
    } catch (e) {
        global.logError('big-brother-eye: ' + e);
        applet = null; box = null;
        timerId = GLib.timeout_add(GLib.PRIORITY_LOW, 2000, tick);
        return GLib.SOURCE_REMOVE;
    }
}

// A blink: smooth close, short hold, smooth open. Returns the lid multiplier 0..1.
// The lazy (game detected) blink is slower and holds the lid down longer, so it reads as tired.
function blinkFactor(bt, lazy) {
    lazy = lazy || 0;
    if (bt < 0) return 1;
    const close = 90 + 60 * lazy, hold = 50 + 80 * lazy, open = 150 + 110 * lazy;
    if (bt < close) return 1 - smooth(bt / close);
    if (bt < close + hold) return 0;
    if (bt < close + hold + open) return smooth((bt - close - hold) / open);
    return 1;
}

// The glare envelope is a single time-based ramp (see glareRamp): 180 ms in, hold while the
// menu is up (or ~300 ms for a plain press), then 300 ms out. Nothing switches instantly.
function step() {
    if (!hook()) { timerId = GLib.timeout_add(GLib.PRIORITY_LOW, 1000, tick); return GLib.SOURCE_REMOVE; }
    let t = now();
    let dt = Math.min(90, Math.max(1, t - st.lastTick));
    st.lastTick = t;
    let [x, y] = global.get_pointer();
    if (x !== st.lastPointer[0] || y !== st.lastPointer[1]) { st.lastPointer = [x, y]; st.lastMove = t; }

    // "Game detected": GameMode flips the glass-profile state file. Poll it slowly; a game is
    // not a per-frame event.
    if (t >= st.nextGameCheck) {
        st.nextGameCheck = t + 2000;
        st.gaming = GLib.file_test(GAMING_STATE, GLib.FileTest.EXISTS);
    }

    // Real pointer travel (not jitter): compare the current position with where it was about
    // 1.3 s ago. Jittering back and forth has a small net displacement and does not wake it.
    st.track.push([t, x, y]);
    while (st.track.length > 2 && t - st.track[0][0] > ACTIVE_WINDOW) st.track.shift();
    if (st.track.length > 1) {
        let [t0, x0, y0] = st.track[0];
        if (t - t0 >= ACTIVE_WINDOW * 0.6 && Math.hypot(x - x0, y - y0) > ACTIVE_PX) {
            st.wakeUntil = t + WAKE_MS;
        }
    }

    // time-based glare envelope: attack, hold, release; every visual channel follows `glare`
    if (st.glareT0) {
        let k = (t - st.glareT0) / st.glareDur;
        st.glare = st.glareFrom + (st.glareTo - st.glareFrom) * smooth(k);
        if (k >= 1) { st.glare = st.glareTo; st.glareT0 = 0; }
    }
    let glaring = st.glareTo > 0 || st.glare > 0.001;
    // a plain press holds briefly, then releases; an open menu holds the glare indefinitely
    if (!st.menuOpen && st.glareTo > 0 && !st.glareT0 && t >= st.holdUntil) {
        glareRamp(0, ANGRY_RELEASE);
        st.menuHold = false;
    }

    // Bored eye while a game is running; the menu (angry eye) and real pointer movement win.
    let lazyWanted = st.gaming && !st.menuOpen && !glaring && t > st.wakeUntil;
    if (lazyWanted && !st.wasLazy) {
        st.lazyT0 = t;
        st.nextBlink = t + rnd(500, 1200);       // a tired blink soon after the game starts
    }
    st.lazyTarget = lazyWanted ? 1 : 0;
    st.lazy += (st.lazyTarget - st.lazy) * (1 - Math.exp(-dt / LAZY_TAU));
    if (st.wasLazy && !lazyWanted) {
        // Waking up: blink once, then look at the pointer (the same trick as the idle sweep).
        if (!st.blinkT0 && !glaring && !st.menuOpen) st.blinkT0 = t;
        st.nextBlink = t + rnd(2600, 7000);
    }
    st.wasLazy = lazyWanted;

    // where the eye is on screen
    let [ex, ey] = area.get_transformed_position();
    let [ew, eh] = area.get_transformed_size();
    ex += ew / 2; ey += eh / 2;
    let dx = x - ex, dy = y - ey, dist = Math.hypot(dx, dy);
    let hovered = Math.abs(dx) <= ew / 2 + 4 && Math.abs(dy) <= eh / 2 + 4;
    st.hovered = hovered;

    // pupil target: follow the pointer; sweep when it has been still for a while
    let tx, ty;
    let idle = t - st.lastMove - IDLE_SWEEP_MS;
    let phase = idle > 0 ? idle % (SWEEP_MS + REST_MS) : -1;
    let sweeping = phase >= 0;
    if (st.lazy > 0.5) sweeping = false;         // a bored eye does not do the alert sweep
    if (glaring || st.menuOpen) sweeping = false; // the angry eye keeps tracking the pointer

    // Coming back from the idle sweep: blink once first, and hold the pupil where the sweep
    // left it, so it cannot spin across the eye to reach the pointer. This only fires on the
    // idle -> tracking edge, so a continuously moving pointer never causes a blink storm.
    if (st.sweeping && !sweeping && !glaring && !st.menuOpen) {
        st.resumeLook = true;
        if (!st.blinkT0) st.blinkT0 = t;
    }
    st.sweeping = sweeping;

    if (phase >= 0 && phase < SWEEP_MS) {
        tx = Math.sin(phase / SWEEP_MS * 2 * Math.PI) * 2.7;
        ty = 0.4 * Math.sin(phase / SWEEP_MS * 4 * Math.PI);
    } else if (phase >= SWEEP_MS) {
        tx = 0; ty = 0;
    } else if (dist < 1) {
        tx = 0; ty = 0;
    } else {
        let m = Math.min(1, dist / 260);
        tx = dx / dist * 2.7 * m;
        ty = dy / dist * 1.5 * m;
    }

    // Bored gaze: a slow left-right glance once every 30 s, otherwise a slightly downward stare.
    if (st.lazy > 0.01) {
        let lookPhase = (t - st.lazyT0) % LAZY_LOOK_MS;
        let lx = 0, ly = 0.30;
        if (lookPhase < LAZY_SWEEP_MS) {
            let p = lookPhase / LAZY_SWEEP_MS;
            lx = Math.sin(p * 2 * Math.PI) * 2.6;
            ly = 0.30 + 0.20 * Math.sin(p * 4 * Math.PI);
        }
        tx = tx * (1 - st.lazy) + lx * st.lazy;
        ty = ty * (1 - st.lazy) + ly * st.lazy;
    }
    let near = dist < NEAR_PX;

    // the glare envelope overrides the pupil size and the lid while it lasts
    let pupilBase = hovered ? 2.3 : near ? 2.0 : 1.5;
    let pupilTarget = pupilBase + (0.95 - pupilBase) * st.glare;

    // blink scheduling (random, sometimes a double blink); never while glaring or holding.
    // The bored eye blinks much more often, as in the sketch.
    if (!glaring && !st.menuOpen && !st.blinkT0 && t >= st.nextBlink) st.blinkT0 = t;
    let blink = 1;
    if (st.blinkT0) {
        let bt = t - st.blinkT0;
        blink = blinkFactor(bt, st.lazy);
        if (bt >= 290 + 250 * st.lazy) {
            let wasResume = st.resumeLook;           // the sweep-resume blink is a single blink
            st.blinkT0 = 0;
            st.blinks++;
            st.resumeLook = false;                   // blink over: now smoothly look at the pointer
            let again = !wasResume && st.blinks % 2 === 1 && Math.random() < (0.22 + 0.25 * st.lazy);
            let gap = st.lazy > 0.5 ? rnd(900, 2400) : rnd(2600, 7000);
            st.nextBlink = t + (again ? 140 : gap);
        }
    }

    // Time-based easing: distance left * (1 - exp(-dt/tau)). Same feel at 60 fps and at idle rate.
    let tau = PUPIL_TAU + (ANGRY_PUPIL_TAU - PUPIL_TAU) * st.glare + 260 * st.lazy;
    let kp = 1 - Math.exp(-dt / tau);
    let kl = 1 - Math.exp(-dt / LID_TAU);
    if (!st.resumeLook) {
        st.px += (tx - st.px) * kp;
        st.py += (ty - st.py) * kp;
    }
    st.pupil += (pupilTarget - st.pupil) * kp;
    let baseTarget = hovered ? HOVER_OPEN : 1;
    baseTarget += (LAZY_OPEN - baseTarget) * st.lazy;
    st.baseOpen += (baseTarget - st.baseOpen) * kl;
    st.tilt = st.glare;
    // Blend the lid towards a hard squint, independent of hover, and never down to the
    // closed-lid line (open < 0.14 would just look like a blink).
    st.open = blink * (st.baseOpen + (ANGRY_OPEN - st.baseOpen) * st.glare) * (1 - 0.05 * st.lazy);
    st.fg = fgColor();

    let key = [st.px.toFixed(2), st.py.toFixed(2), st.pupil.toFixed(2), st.open.toFixed(2),
               st.tilt.toFixed(2), st.lazy.toFixed(2), st.fg.join()].join('|');
    let moving = key !== st.drawn || st.blinkT0 || st.glareT0;
    if (key !== st.drawn) { st.drawn = key; area.queue_repaint(); }
    timerId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, moving ? FAST_MS : SLOW_MS, tick);
    return GLib.SOURCE_REMOVE;
}

function init(metadata) {}

function enable() {
    st = newState();
    applet = null;
    // read-only probes for scripts/test-eye.sh
    global.__lgEyeProbe = () => st ? `px=${st.px.toFixed(1)} py=${st.py.toFixed(1)} open=${st.open.toFixed(2)} base=${st.baseOpen.toFixed(2)} pupil=${st.pupil.toFixed(2)} tilt=${st.tilt.toFixed(2)} glare=${st.glare.toFixed(2)} hover=${st.hovered ? 1 : 0} angry=${(st.glareTo > 0 || st.glare > 0.001) ? 1 : 0} sweep=${st.sweeping ? 1 : 0} resume=${st.resumeLook ? 1 : 0} menu=${st.menuOpen ? 1 : 0} lazy=${st.lazy.toFixed(2)} gaming=${st.gaming ? 1 : 0} wake=${(st.wakeUntil > now()) ? 1 : 0}` : 'no state';
    global.__lgEyeAngry = () => triggerAngry() ? 'angry' : 'no state';
    // test hooks: pretend GameMode detected/ended a game, and jump the 30 s glance clock
    global.__lgEyeGaming = on => {
        if (!st) return 'no state';
        st.gaming = !!on;
        st.nextGameCheck = now() + 60000;
        if (on) { st.lazyT0 = now(); st.wakeUntil = 0; }
        return st.gaming ? 'gaming' : 'daily';
    };
    global.__lgEyeLazyLook = ms => {
        if (!st) return 'no state';
        st.lazyT0 = now() - (ms || 0);
        return 'look';
    };
    // test hook: pretend the pointer has been still long enough for the surveillance sweep
    global.__lgEyeIdle = ms => { if (!st) return 'no state'; st.lastMove = now() - (ms || (IDLE_SWEEP_MS + 1500)); st.lastPointer = global.get_pointer(); return 'idle'; };
    timerId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 500, tick);
}

function disable() {
    if (timerId) { GLib.source_remove(timerId); timerId = 0; }
    unhookMenu();
    unpatchTooltip();
    delete global.__lgEyeProbe;
    delete global.__lgEyeAngry;
    delete global.__lgEyeIdle;
    delete global.__lgEyeGaming;
    delete global.__lgEyeLazyLook;
    try {
        if (box && area && box.get_child() === area) {
            box.set_child(savedIcon || null);
        }
        if (applet && savedTooltip !== null) applet.set_applet_tooltip(savedTooltip || 'Menu');
    } catch (e) {}
    if (area) {
        try { if (repaintId) area.disconnect(repaintId); } catch (e) {}
        area.destroy();
    }
    area = null; box = null; savedIcon = null; applet = null; savedTooltip = null; repaintId = 0;
}
