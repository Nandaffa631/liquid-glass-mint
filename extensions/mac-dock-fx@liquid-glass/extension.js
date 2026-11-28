// Mac Dock FX: macOS-style magnification + launch bounce for the grouped window list.
//
// Only touches visual transforms (scale / translation) of the window-list icons; never their layout,
// windows or settings. disable() puts every transform back to 1.0 / 0 and restores the original
// launch animation. Nothing here creates long-lived GObject clients (see the 2026-11-26 crash notes).
const AppletManager = imports.ui.appletManager;
const Clutter = imports.gi.Clutter;
const GLib = imports.gi.GLib;
const Meta = imports.gi.Meta;
const GObject = imports.gi.GObject;
const St = imports.gi.St;
const Main = imports.ui.main;
const Tooltips = imports.ui.tooltips;
const PopupMenu = imports.ui.popupMenu;
const MessageTray = imports.ui.messageTray;

const APPLET_UUID = 'grouped-window-list@cinnamon.org';

const MAX_SCALE = 1.55;     // icon right under the pointer
const RANGE = 2.3;          // how many icon widths the magnification reaches on each side
const SMOOTH_MS = 55;       // time constant of the follow animation (lower = snappier)
const FRAME_MS = 16;
const BOUNCE_HEIGHT = 0.65; // in icon heights
const BOUNCE_MS = 290;      // up (or down) time of one bounce
const MAX_BOUNCES = 3;

let applet = null;
let signalIds = [];
let tickId = 0;
let findId = 0;
let lastTick = 0;
let patchedProto = null;
let originalAnimate = null;
let current = new Map();    // item actor -> {s, tx}
let sharpenId = 0;
let geom = new Map();        // item actor -> last good {x, w, h}
let rowGeom = null;         // last good {wx, wy, pw, ph} of the icon row
let logCount = 0;
let DEBUG = false;
let frame = 0;
let sharpened = new Set();   // St.Icon actors we loaded at high resolution
let dotLayer = null;         // running-app dots (macOS style), drawn above the dock
let dots = new Map();        // item actor -> dot widget
let dotsId = 0;
let originalTooltipShow = null;
let topReserve = null;       // invisible full-width strut under the floating top-bar pill
let reserveId = 0;
const TOP_GAP = 4;           // px between screen edge, pill and maximized windows
let origMenuOpen = null;     // PopupMenu.prototype.open/close before the pop animation was added
let origMenuClose = null;
let topHover = new Map();    // top-bar applet actor -> [signal ids]
const TOP_HOVER_SCALE = 1.1;
let frameSig = 0, frameLogId = 0, frameTimes = [];   // debug only: frame pacing stats
let beforeSig = 0, paintStart = 0, paintTimes = [];
let layoutMark = 0, layoutTimes = [];   // debug: resize applied -> paint start
let menuApplet = null;       // the main menu applet we sped up
let animWatch = null;        // debug: frame gaps during one menu open animation
let trayPatched = null;      // Main.messageTray we gave macOS-style banner animations
let origEndSessionCaps = null;   // EndSessionDialog.prototype._getCapabilities before StandBy was added

function init(metadata) {}

function enable() {
    DEBUG = GLib.file_test(GLib.get_user_cache_dir() + '/mac-dock-fx-debug', GLib.FileTest.EXISTS);
    patchTooltips();
    patchMenus();
    patchNotifications();
    patchEndSessionDialog();
    if (DEBUG) startFrameStats();
    createTopReserve();
    findApplet(0);
}

function disable() {
    if (findId) { GLib.source_remove(findId); findId = 0; }
    if (sharpenId) { GLib.source_remove(sharpenId); sharpenId = 0; }
    stopTick();
    unsharpenAll();
    destroyDots();
    disconnectApplet();
    resetAll();
    if (patchedProto && originalAnimate) patchedProto.animate = originalAnimate;
    patchedProto = null;
    originalAnimate = null;
    if (originalTooltipShow) Tooltips.PanelItemTooltip.prototype.show = originalTooltipShow;
    originalTooltipShow = null;
    destroyTopReserve();
    unpatchMenus();
    detachTopHover();
    unpatchMenuApplet();
    unpatchNotifications();
    unpatchEndSessionDialog();
    stopFrameStats();
}

// ---- power dialog: a StandBy button, and "Suspend" called "Sleep" ----
// The Shut Down dialog (Super menu -> power, or the power key) offers Cancel / Suspend / Restart /
// Shut Down. Add "StandBy" (the full-screen clock; leaving it goes to the lock screen) next to
// Suspend, and show Suspend as "Sleep", which is what it is (suspend to RAM, like Windows sleep).
const DIALOG_MODE_SHUTDOWN = 1;   // endSessionDialog.js DialogMode.SHUTDOWN (not exported: a module const)
function patchEndSessionDialog() {
    let mod = imports.ui.endSessionDialog;
    let proto = mod.EndSessionDialog.prototype;
    if (origEndSessionCaps) return;
    origEndSessionCaps = proto._getCapabilities;
    let original = origEndSessionCaps;
    let standby = GLib.get_home_dir() + '/.local/bin/glass-standby';
    let suspendLabel = imports.gettext.domain('cinnamon').gettext('Suspend');
    proto._getCapabilities = function(result, error) {
        original.call(this, result, error);
        try {
            if (error || this._mode !== DIALOG_MODE_SHUTDOWN) return;
            let buttons = this.buttonLayout.get_children();
            let sleepBtn = buttons.find(b => b.label === suspendLabel || b.label === 'Suspend');
            if (sleepBtn) sleepBtn.label = 'Sleep';
            if (!GLib.file_test(standby, GLib.FileTest.IS_EXECUTABLE)) return;
            let btn = this.addButton({
                label: 'StandBy',
                action: () => {
                    this._dialogProxy.CancelRemote();   // close the dialog the normal way
                    GLib.timeout_add(GLib.PRIORITY_DEFAULT, 350, () => {
                        imports.misc.util.spawn([standby, '--idle']);   // --idle: leaving shows the lock screen
                        return GLib.SOURCE_REMOVE;
                    });
                },
            });
            let at = sleepBtn ? buttons.indexOf(sleepBtn) : 1;
            this.buttonLayout.set_child_at_index(btn, Math.max(0, at));
        } catch (e) {
            global.logError('mac-dock-fx: power dialog StandBy button: ' + e);
        }
    };
}

function unpatchEndSessionDialog() {
    if (!origEndSessionCaps) return;
    imports.ui.endSessionDialog.EndSessionDialog.prototype._getCapabilities = origEndSessionCaps;
    origEndSessionCaps = null;
}

// ---- notification banners like macOS ----
// Cinnamon fades a banner in and slides it up when it goes. Here: it pops out of the top-right corner
// with a soft spring, and slides out to the right when it goes. Blur Cinnamon hooks the prototype's
// _hideNotification to remove its blur backdrop, so hiding still goes through the prototype chain and
// only the animation parameters are changed. Showing keeps the banner in place (no slide) so Blur's
// backdrop, which sits at the banner's final position, always matches it.
function patchNotifications() {
    let tray = Main.messageTray;
    if (!tray || trayPatched) return;
    tray._updateShowingNotification = function() {
        let bin = this._notificationBin;
        bin.remove_all_transitions();
        this._notificationState = MessageTray.State.SHOWING;
        let fresh = bin.opacity < 128;
        bin.set_pivot_point(1.0, 0.0);
        bin.translation_x = 0;
        if (fresh) bin.set_scale(0.9, 0.9);
        bin.ease({opacity: 255, duration: 200, mode: Clutter.AnimationMode.EASE_OUT_QUAD});
        bin.ease({
            scale_x: 1, scale_y: 1,
            duration: fresh ? 380 : 150,
            mode: fresh ? Clutter.AnimationMode.EASE_OUT_BACK : Clutter.AnimationMode.EASE_OUT_QUAD,
            onComplete: () => this._showNotificationCompleted(),
        });
    };
    tray._hideNotification = function() {
        let bin = this._notificationBin;
        let protoEase = bin.ease;
        bin.ease = function(params) {
            let q = Object.assign({}, params);
            let done = params.onComplete;
            delete q.y;                                   // no slide up...
            q.translation_x = Math.round(bin.width * 0.5) + 48;   // ...slide out to the right
            q.scale_x = 0.96; q.scale_y = 0.96;
            q.duration = 280;
            q.mode = Clutter.AnimationMode.EASE_IN_CUBIC;
            q.onComplete = () => { bin.translation_x = 0; bin.set_scale(1, 1); if (done) done(); };
            bin.set_pivot_point(1.0, 0.0);
            return protoEase.call(bin, q);
        };
        try {
            Object.getPrototypeOf(this)._hideNotification.call(this);
        } finally {
            delete bin.ease;
        }
    };
    trayPatched = tray;
}

function unpatchNotifications() {
    if (!trayPatched) return;
    try { delete trayPatched._updateShowingNotification; delete trayPatched._hideNotification; } catch (e) {}
    try { trayPatched._notificationBin.translation_x = 0; trayPatched._notificationBin.set_scale(1, 1); } catch (e) {}
    trayPatched = null;
}

// ---- main menu opens smoothly ----
// Measured: opening the main menu froze one frame for ~240 ms. Right after opening, Cinnamon's menu
// re-shows all its app buttons from an idle callback, i.e. in the middle of the open animation.
// (Keeping them shown made it worse, ~600 ms, because then every open lays them all out first.)
// So: while that menu opens, idle work it queues is started only after the pop animation (280 ms).
const MENU_DEFER_MS = 320;
function patchMenuApplet() {
    let inst = null;
    try { inst = AppletManager.getRunningInstancesForUuid('menu@cinnamon.org')[0] || null; } catch (e) {}
    if (!inst || inst === menuApplet || !inst.menu) return;
    unpatchMenuApplet();
    inst.menu._lgDeferIdle = true;
    // Resizing the menu by dragging its edge re-lays out the whole app list on every pointer event; a
    // gaming mouse sends 500-1000 of them per second. Apply at most one new size per frame (the last one).
    if (typeof inst._onBoxResized === 'function') {
        let origResized = inst._onBoxResized;
        let pending = null;
        let parked = null;   // app buttons hidden for the duration of a resize drag
        let pausedBlur = null; // Blur Cinnamon backdrop actors paused for the duration of a resize drag
        let blockedIds = [];   // Blur Cinnamon's per-menu handlers blocked during the drag
        const KEEP = 12;     // visible app buttons kept while resizing (about one screenful)
        inst._onBoxResized = function(w, h) {
            if (DEBUG) global.log(`mdfx resize request ${Math.round(w)}x${Math.round(h)} pending=${!!pending}`);
            let r = inst._resizer;
            // Every size step re-lays out every app button (hundreds), ~300 ms each. While dragging, park
            // the ones past the first KEEP visible; they come back exactly as they were when the drag ends.
            if (r && r.resizingInProgress && !parked) {
                parked = [];
                let kept = 0;
                for (let b of (inst._applicationsButtons || [])) {
                    if (!b.actor.visible) continue;
                    if (kept < KEEP) { kept++; continue; }
                    b.actor.hide(); parked.push(b.actor);
                }
                // Blur Cinnamon re-sizes/re-clips its backdrop on every size step (~10 ms per frame, measured):
                // pause it while dragging (the menu shows its plain tinted glass), bring it back on release.
                pausedBlur = blurBackdropsFor(inst.menu.actor);
                pausedBlur.forEach(a => a.hide());
                // Blur also re-clips on every 'notify::allocation' and walks the whole menu tree for accent
                // colours on every 'queue-relayout' of the menu. Hold both until the drag ends.
                blockedIds = [];
                try {
                    let sm = inst.menu.blurCinnamonSignalManager;
                    for (let [sig, obj, cb, id] of (sm && sm._storage) || []) {
                        if (obj === inst.menu.actor && (sig === 'notify::allocation' || sig === 'queue-relayout')) {
                            GObject.signal_handler_block(obj, id); blockedIds.push(id);
                        }
                    }
                } catch (e) {}
                if (DEBUG) global.log(`mdfx resize: paused ${pausedBlur.length} blur actor(s), blocked ${blockedIds.length} Blur handler(s)`);
            } else if (r && !r.resizingInProgress && parked) {
                let list = parked; parked = null;
                let blur = pausedBlur || []; pausedBlur = null;
                let ids = blockedIds; blockedIds = [];
                for (let id of ids) { try { GObject.signal_handler_unblock(inst.menu.actor, id); } catch (e) {} }
                GLib.idle_add(GLib.PRIORITY_DEFAULT_IDLE, () => {
                    list.forEach(a => { try { a.show(); } catch (e) {} });
                    blur.forEach(a => { try { a.show(); } catch (e) {} });
                    try { inst.menu.actor.notify('allocation'); } catch (e) {}   // let Blur re-clip to the final size
                    return GLib.SOURCE_REMOVE;
                });
            }
            let first = !pending;
            pending = [w, h];
            if (first) {
                Meta.later_add(Meta.LaterType.BEFORE_REDRAW, () => {
                    let [pw, ph] = pending; pending = null;
                    if (DEBUG) layoutMark = GLib.get_monotonic_time();
                    try { origResized.call(inst, pw, ph); } catch (e) { global.logError('mdfx resize apply failed: ' + e); }
                    if (DEBUG) global.log(`mdfx resize applied ${Math.round(pw)}x${Math.round(ph)}`);
                    return false;
                });
                global.stage.queue_redraw();   // make sure that next frame actually comes
            }
        };
    }
    menuApplet = inst;
}

// Blur Cinnamon's backdrop for an open popup lives in global.overlay_group, clipped to the menu's rect
// (viewports also carry _blurCinnamonVisibleRect). Find the visible ones that sit on this menu.
function blurBackdropsFor(menuActor) {
    let out = [];
    try {
        let [mx, my] = menuActor.get_transformed_position();
        let [mw, mh] = menuActor.get_transformed_size();
        for (let c of global.overlay_group.get_children()) {
            if (!c.visible) continue;
            let r = c._blurCinnamonVisibleRect || (c.has_clip ? c.get_clip() : null);
            if (!r) continue;
            let [x, y, w, h] = r;
            if (w < 10 || h < 10) continue;
            if (Math.abs(x - mx) < 90 && Math.abs(y - my) < 90 && Math.abs(w - mw) < 180 && Math.abs(h - mh) < 180) out.push(c);
        }
    } catch (e) {}
    return out;
}

function unpatchMenuApplet() {
    if (menuApplet && menuApplet.menu) { try { delete menuApplet.menu._lgDeferIdle; } catch (e) {} }
    if (menuApplet) { try { delete menuApplet._onBoxResized; } catch (e) {} }
    menuApplet = null;
}

// ---- debug: frame pacing (only with ~/.cache/mac-dock-fx-debug) ----
function startFrameStats() {
    let last = 0;
    beforeSig = global.stage.connect('before-paint', () => { paintStart = GLib.get_monotonic_time(); if (layoutMark) { layoutTimes.push((paintStart - layoutMark) / 1000); layoutMark = 0; } });
    frameSig = global.stage.connect('after-paint', () => {
        let now = GLib.get_monotonic_time();
        if (paintStart) paintTimes.push((now - paintStart) / 1000);
        if (last) frameTimes.push((now - last) / 1000);
        if (animWatch && last) {
            if (now - animWatch.t0 <= 300000) animWatch.gaps.push((now - Math.max(last, animWatch.t0)) / 1000);
            else { let g = animWatch.gaps; animWatch = null;
                   global.log(`mdfx menu-anim frames=${g.length} max=${Math.max(...g, 0).toFixed(1)}ms >25ms=${g.filter(v => v > 25).length} gaps=${g.map(v => Math.round(v)).join(',')}`); }
        }
        last = now;
    });
    frameLogId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 1000, () => {
        let t = frameTimes.filter(v => v < 1000);   // ignore idle gaps (nothing to draw)
        frameTimes = [];
        let pt = paintTimes.slice().sort((a, b) => a - b); paintTimes = [];
        if (pt.length > 5) global.log(`mdfx paint n=${pt.length} p50=${pt[Math.floor(pt.length / 2)].toFixed(1)}ms p95=${pt[Math.floor(pt.length * 0.95)].toFixed(1)}ms`);
        let lt = layoutTimes.slice().sort((a, b) => a - b); layoutTimes = [];
        if (lt.length > 5) global.log(`mdfx layout n=${lt.length} p50=${lt[Math.floor(lt.length / 2)].toFixed(1)}ms p95=${lt[Math.floor(lt.length * 0.95)].toFixed(1)}ms`);
        if (t.length < 3) return GLib.SOURCE_CONTINUE;
        t.sort((a, b) => a - b);
        let q = f => t[Math.min(t.length - 1, Math.floor(t.length * f))].toFixed(1);
        global.log(`mdfx frames n=${t.length} p50=${q(0.5)}ms p95=${q(0.95)}ms max=${t[t.length - 1].toFixed(1)}ms >25ms=${t.filter(v => v > 25).length} >50ms=${t.filter(v => v > 50).length}`);
        return GLib.SOURCE_CONTINUE;
    });
}

function stopFrameStats() {
    if (frameSig) { try { global.stage.disconnect(frameSig); } catch (e) {} frameSig = 0; }
    if (beforeSig) { try { global.stage.disconnect(beforeSig); } catch (e) {} beforeSig = 0; }
    if (frameLogId) { GLib.source_remove(frameLogId); frameLogId = 0; }
    frameTimes = [];
}

// ---- menus pop open like macOS ----
// Cinnamon only fades a menu in and slides it 12 px. Add a scale from 0.9 that grows out of the button
// that opened it (and a small shrink when it closes). Only when Cinnamon itself animates the menu.
function patchMenus() {
    if (origMenuOpen) return;
    let proto = PopupMenu.PopupMenu.prototype;
    origMenuOpen = proto.open;
    origMenuClose = proto.close;
    let oOpen = origMenuOpen, oClose = origMenuClose;
    proto.open = function(animate) {
        let wasOpen = this.isOpen;
        let M = imports.mainloop, origIdle = null;
        if (this._lgDeferIdle && !wasOpen) {
            origIdle = M.idle_add;
            M.idle_add = (fn, prio) => GLib.timeout_add(GLib.PRIORITY_DEFAULT_IDLE, MENU_DEFER_MS,
                                                          () => fn() ? GLib.SOURCE_CONTINUE : GLib.SOURCE_REMOVE);
        }
        let tOpen = GLib.get_monotonic_time();
        try {
            oOpen.call(this, animate);
        } finally {
            if (origIdle) M.idle_add = origIdle;
        }
        if (DEBUG && this._lgDeferIdle) {
            global.log(`mdfx menu open() took ${((GLib.get_monotonic_time() - tOpen) / 1000).toFixed(1)}ms`);
            let snap = () => {
                try {
                    let top = Main.panelManager.panels.find(p => p && p.panelPosition === 0);
                    return [top._leftBox, top._centerBox, top._rightBox].map(b => b.get_children().map(c => {
                        let n = (c._applet && c._applet._uuid) ? c._applet._uuid.split('@')[0] : c.toString().slice(-20);
                        return n + '=' + Math.round(c.get_preferred_width(-1)[1]) + (c.visible ? '' : '(hidden)');
                    }).join(' ')).join(' | ') + ' panelW=' + Math.round(top.actor.width);
                } catch (e) { return 'err ' + e; }
            };
            global.log('mdfx topbar at open : ' + snap());
            let menuActor = this.actor;
            GLib.timeout_add(GLib.PRIORITY_DEFAULT, 400, () => {
                global.log('mdfx topbar +400ms : ' + snap());
                global.log(`mdfx menu actor x=${Math.round(menuActor.x)} y=${Math.round(menuActor.y)} w=${Math.round(menuActor.width)} h=${Math.round(menuActor.height)}`);
                return GLib.SOURCE_REMOVE;
            });
        }
        if (wasOpen || !this.isOpen) return;
        try {
            let a = this.actor;
            a.remove_transition('scale-x'); a.remove_transition('scale-y');
            if (!this.animating) { a.set_scale(1, 1); return; }
            let [mw, mh] = a.get_size();
            let px = 0.5, py = 0;
            if (this.sourceActor && mw > 0 && mh > 0) {
                let [sx, sy] = this.sourceActor.get_transformed_position();
                let [sw, sh] = this.sourceActor.get_transformed_size();
                let [fx, fy] = this._calculatePosition();
                px = Math.min(1, Math.max(0, (sx + sw / 2 - fx) / mw));
                py = (sy + sh / 2) <= fy + mh / 2 ? 0 : 1;   // grow from the edge that faces the button
            }
            a.set_pivot_point(px, py);
            if (DEBUG && this._lgDeferIdle) animWatch = {t0: GLib.get_monotonic_time(), gaps: []};
            a.set_scale(0.9, 0.9);
            a.ease({scale_x: 1, scale_y: 1, duration: 240, mode: Clutter.AnimationMode.EASE_OUT_QUINT});
        } catch (e) {}
    };
    proto.close = function(animate) {
        let wasOpen = this.isOpen;
        oClose.call(this, animate);
        if (!wasOpen) return;
        try {
            let a = this.actor;
            if (this.animating) {
                a.ease({scale_x: 0.95, scale_y: 0.95, duration: 150, mode: Clutter.AnimationMode.EASE_IN_QUAD});
            } else {
                a.remove_transition('scale-x'); a.remove_transition('scale-y');
                a.set_scale(1, 1);
            }
        } catch (e) {}
    };
}

function unpatchMenus() {
    if (!origMenuOpen) return;
    PopupMenu.PopupMenu.prototype.open = origMenuOpen;
    PopupMenu.PopupMenu.prototype.close = origMenuClose;
    origMenuOpen = null;
    origMenuClose = null;
}

// ---- top bar as fluid as the dock ----
// Each top-bar applet grows a little under the pointer and dips when pressed, with the same easing
// family as the dock. Uses St's own hover tracking, so moving over an applet's children does not flicker.
function attachTopHover() {
    let top = null;
    try { top = Main.panelManager.panels.find(p => p && p.panelPosition === 0 && p.monitorIndex === Main.layoutManager.primaryIndex); } catch (e) {}
    if (!top) return;
    for (let box of [top._leftBox, top._centerBox, top._rightBox]) {
        if (!box) continue;
        for (let a of box.get_children()) {
            if (topHover.has(a) || !(a instanceof St.Widget)) continue;
            let ids = [];
            let grow = (to, ms, mode) => {
                try {
                    a.set_pivot_point(0.5, 0.5);
                    a.ease({scale_x: to, scale_y: to, duration: ms, mode: mode});
                } catch (e) {}
            };
            a.track_hover = true;
            ids.push(a.connect('notify::hover', () => grow(a.hover ? TOP_HOVER_SCALE : 1.0, a.hover ? 160 : 220,
                                                         Clutter.AnimationMode.EASE_OUT_QUAD)));
            ids.push(a.connect('button-press-event', () => { grow(0.9, 90, Clutter.AnimationMode.EASE_OUT_QUAD); return Clutter.EVENT_PROPAGATE; }));
            ids.push(a.connect('button-release-event', () => { grow(a.hover ? TOP_HOVER_SCALE : 1.0, 260, Clutter.AnimationMode.EASE_OUT_BACK); return Clutter.EVENT_PROPAGATE; }));
            ids.push(a.connect('destroy', () => topHover.delete(a)));
            topHover.set(a, ids);
        }
    }
}

function detachTopHover() {
    for (let [a, ids] of topHover) {
        for (let id of ids) { try { a.disconnect(id); } catch (e) {} }
        try { a.remove_transition('scale-x'); a.remove_transition('scale-y'); a.set_scale(1, 1); } catch (e) {}
    }
    topHover.clear();
}

// ---- floating top bar ----
// The top bar is a pill that floats TOP_GAP px below the screen edge. Cinnamon only makes a strut for
// chrome touching the edge, so a floating panel would let maximized windows slide under it. This
// invisible, non-reactive actor reserves the row instead: pill height + a gap above and below.
function createTopReserve() {
    if (topReserve) return;
    topReserve = new St.Widget({reactive: false, opacity: 0});
    Main.layoutManager.addChrome(topReserve, {affectsStruts: true, affectsInputRegion: false, visibleInFullscreen: false});
    syncTopReserve();
    attachTopHover();
    patchMenuApplet();
    reserveId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 2000, () => { syncTopReserve(); attachTopHover(); patchMenuApplet(); return GLib.SOURCE_CONTINUE; });
}

function destroyTopReserve() {
    if (reserveId) { GLib.source_remove(reserveId); reserveId = 0; }
    if (topReserve) {
        try { Main.layoutManager.removeChrome(topReserve); } catch (e) {}
        try { topReserve.destroy(); } catch (e) {}
    }
    topReserve = null;
}

function syncTopReserve() {
    if (!topReserve) return;
    try {
        let m = Main.layoutManager.primaryMonitor;
        let top = Main.panelManager.panels.find(p => p && p.panelPosition === 0 && p.monitorIndex === Main.layoutManager.primaryIndex);
        let h = top ? Math.round(top.actor.height) + 2 * TOP_GAP : 0;
        if (topReserve.x !== m.x || topReserve.y !== m.y) topReserve.set_position(m.x, m.y);
        if (topReserve.width !== m.width || topReserve.height !== h) topReserve.set_size(m.width, Math.max(1, h));
    } catch (e) {}
}

// ---- dock labels ----
// Cinnamon puts a dock item's tooltip right above the panel, where the magnified icon now is.
// Like macOS, show the name centred above the (possibly magnified) icon instead. Other tooltips untouched.
function patchTooltips() {
    if (originalTooltipShow) return;
    originalTooltipShow = Tooltips.PanelItemTooltip.prototype.show;
    let orig = originalTooltipShow;
    Tooltips.PanelItemTooltip.prototype.show = function() {
        orig.call(this);
        try {
            let actor = this._panelItem && this._panelItem.actor;
            if (!actor || !actor._delegate || !actor._delegate.groupState || !this._tooltip.visible) return;
            if (this.orientation !== St.Side.BOTTOM) return;
            let [ix, iy] = actor.get_transformed_position();
            let [iw] = actor.get_transformed_size();
            let [, , tw, th] = this._tooltip.get_preferred_size();
            let x = Math.round(ix + iw / 2 - tw / 2);
            let y = Math.round(iy - th - 10);
            this._tooltip.set_position(Math.max(0, x), Math.min(this._tooltip.y, y));
        } catch (e) {}
    };
}

// ---- finding the window list (it may load after us, or be reloaded later) ----
function findApplet(tries) {
    let found = null;
    try {
        let list = AppletManager.getRunningInstancesForUuid(APPLET_UUID);
        // prefer the instance on the bottom panel (the dock)
        found = list.find(a => a.panel && a.panel.panelPosition === 1) || list[0] || null;
    } catch (e) { found = null; }

    if (found && getItems(found).length > 0) {
        attach(found);
        return;
    }
    if (tries < 60) {
        findId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 1000, () => {
            findId = 0;
            findApplet(tries + 1);
            return GLib.SOURCE_REMOVE;
        });
    }
}

function attach(a) {
    disconnectApplet();
    applet = a;
    let start = () => { startTick(); return Clutter.EVENT_PROPAGATE; };
    signalIds.push(applet.actor.connect('enter-event', start));
    signalIds.push(applet.actor.connect('motion-event', start));
    signalIds.push(applet.actor.connect('destroy', () => {
        // the applet was reloaded: forget it and look for the new one
        signalIds = [];
        applet = null;
        stopTick();
        current.clear();
        if (patchedProto && originalAnimate) patchedProto.animate = originalAnimate;
        patchedProto = null;
        originalAnimate = null;
        findApplet(0);
    }));
    patchAnimate(getItems(applet)[0]);
    sharpenAll();
    // icons get rebuilt when apps open/close; re-check them now and then (cheap: a few property reads)
    if (!sharpenId) sharpenId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 3000, () => { sharpenAll(); return GLib.SOURCE_CONTINUE; });
    createDots();
}

// ---- running-app dots ----
// macOS marks open apps with a small dot under the icon instead of a tile behind it. The dots live in
// their own chrome layer (not inside the window list, whose containers lay out every child), follow
// the icons' on-screen position, fade with the dock and are hidden over fullscreen windows.
function createDots() {
    if (dotLayer) return;
    dotLayer = new St.Widget({reactive: false, x: 0, y: 0});
    Main.layoutManager.addChrome(dotLayer, {visibleInFullscreen: false, affectsInputRegion: false, affectsStruts: false});
    dotsId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 200, () => { syncDots(); return GLib.SOURCE_CONTINUE; });
    syncDots();
}

function destroyDots() {
    if (dotsId) { GLib.source_remove(dotsId); dotsId = 0; }
    if (dotLayer) {
        try { Main.layoutManager.removeChrome(dotLayer); } catch (e) {}
        try { dotLayer.destroy(); } catch (e) {}
    }
    dotLayer = null;
    dots.clear();
}

function syncDots() {
    if (!dotLayer) return;
    if (!applet || !applet.panel || !applet.panel.actor) { dotLayer.hide(); return; }
    let panel = applet.panel.actor;
    let box = applet.actor.get_parent();
    let shown = panel.visible && panel.scale_x > 0.01 && panel.opacity > 0;
    if (!shown) { dotLayer.hide(); return; }
    dotLayer.show();
    dotLayer.opacity = Math.round(panel.opacity * (box ? box.opacity : 255) / 255);
    let [, py] = panel.get_transformed_position();
    let [, ph] = panel.get_transformed_size();
    let alive = new Set();
    for (let it of getItems(applet)) {
        let running = false;
        try { running = it._delegate.groupState.metaWindows.length > 0; } catch (e) {}
        if (!running) continue;
        alive.add(it);
        let dot = dots.get(it);
        if (!dot) {
            dot = new St.Widget({style_class: 'lg-dock-dot', reactive: false}) /* colour from the theme (light/dark) */;
            dotLayer.add_child(dot);
            dots.set(it, dot);
        }
        let [ix] = it.get_transformed_position();
        let [iw] = it.get_transformed_size();
        dot.set_position(Math.round(ix + iw / 2 - 2.5), Math.round(py + ph - 6));
    }
    for (let [it, dot] of dots) {
        if (!alive.has(it)) { try { dot.destroy(); } catch (e) {} dots.delete(it); }
    }
}

// ---- crisp magnification ----
// Scaling a 32 px texture to 1.55x blurs it. Load each icon at MAX_SCALE x its size but keep its
// layout size, so it is drawn downscaled at rest and at (close to) native resolution when magnified.
function sharpenAll() {
    if (!applet) return;
    for (let it of getItems(applet)) {
        try {
            let icon = it._delegate.iconBox && it._delegate.iconBox.get_child();
            if (!icon || !(icon instanceof St.Icon)) continue;
            let size = icon.icon_size;
            if (size <= 0 || (icon._macHi && size === icon._macHi)) continue;
            if (DEBUG) global.log(`mdfx sharpen ${it._delegate.groupState.appId} size=${size} had=${icon._macHi}`);
            if (icon._macHi && logCount < 5) { logCount++; global.log(`mac-dock-fx: icon size was reset ${icon._macHi} -> ${size}`); }
            let px = Math.round(size * global.ui_scale);
            icon._macBase = size;
            icon._macHi = Math.ceil(size * MAX_SCALE);
            icon.set_size(px, px);
            icon.icon_size = icon._macHi;
            if (!sharpened.has(icon)) {
                sharpened.add(icon);
                icon.connect('destroy', () => sharpened.delete(icon));
            }
        } catch (e) {}
    }
}

function unsharpenAll() {
    for (let icon of sharpened) {
        try {
            if (icon._macBase) icon.icon_size = icon._macBase;
            icon.set_size(-1, -1);
            delete icon._macHi;
            delete icon._macBase;
        } catch (e) {}
    }
    sharpened.clear();
}

function disconnectApplet() {
    if (applet) {
        for (let id of signalIds) { try { applet.actor.disconnect(id); } catch (e) {} }
    }
    signalIds = [];
    applet = null;
}

function getItems(a) {
    let items = [];
    try {
        for (let box of a.actor.get_children()) {
            for (let child of box.get_children()) {
                if (child._delegate && child._delegate.groupState && child.visible) items.push(child);
            }
        }
    } catch (e) {}
    items.sort((p, q) => p.x - q.x);
    return items;
}

// ---- magnification ----
function startTick() {
    if (tickId || !applet) return;
    sharpenAll();   // catch icons the window list rebuilt since the last check
    lastTick = GLib.get_monotonic_time();
    tickId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, FRAME_MS, tick);
}

function stopTick() {
    if (tickId) { GLib.source_remove(tickId); tickId = 0; }
}

function tick() {
    if (!applet) { tickId = 0; return GLib.SOURCE_REMOVE; }
    let now = GLib.get_monotonic_time();
    let dt = Math.max(1, (now - lastTick) / 1000);
    lastTick = now;
    let k = 1 - Math.exp(-dt / SMOOTH_MS);

    let items = getItems(applet);
    if (items.length === 0) { tickId = 0; return GLib.SOURCE_REMOVE; }

    let [px, py, mods] = global.get_pointer();
    let dragging = (mods & Clutter.ModifierType.BUTTON1_MASK) !== 0;
    // The dock re-styles itself a couple of times per second, and during that relayout the window
    // list reports bogus sizes for a frame. Using those made the icon "beat", so only trust
    // geometry from a finished allocation and fall back to the last good values otherwise.
    let parent = items[0].get_parent();
    let [rx, ry] = parent.get_transformed_position();
    if (parent.has_allocation() && parent.width > 1 && !parent.needs_allocate) {
        rowGeom = {wx: rx, wy: ry, pw: parent.width, ph: parent.height};
    } else if (DEBUG) global.log(`mdfx row geometry not ready (w=${parent.width})`);
    if (!rowGeom) return GLib.SOURCE_CONTINUE;
    let {wx, wy} = rowGeom;
    let g = items.map(it => {
        let last = geom.get(it);
        if (it.has_allocation() && it.width > 1) {
            let now = {x: it.x, w: it.width, h: it.height};
            if (DEBUG && last && (Math.abs(last.x - now.x) > 0.5 || Math.abs(last.w - now.w) > 0.5))
                global.log(`mdfx geometry changed ${it._delegate.groupState.appId}: x ${last.x}->${now.x} w ${last.w}->${now.w}`);
            geom.set(it, now);
            return now;
        }
        if (DEBUG) global.log(`mdfx item geometry not ready ${it._delegate.groupState.appId}`);
        return last || {x: it.x, w: Math.max(1, it.width), h: it.height};
    });
    let w = g[0].w;
    let h = g[0].h;
    // Stage 37: no magnification while the dock itself is moving (rising with its spring or sinking). With the
    // pointer resting on the bottom edge, the moving row crossed the pointer back and forth during the overshoot and
    // the icons pumped up and down (reports/dock-hover-tweaks.txt: 7 direction flips with the pointer still).
    let dockActor = applet.panel ? applet.panel.actor : null;
    let dockMoving = !!(dockActor && (dockActor.get_transition('y') || dockActor.opacity < 255));
    let inside = !dragging && !dockMoving &&
        px >= wx - w && px <= wx + rowGeom.pw + w &&
        py >= wy - h * (MAX_SCALE - 1) - 6 && py <= wy + rowGeom.ph + 10;

    // target scales (cosine falloff around the pointer), measured on the untransformed layout
    let targets = items.map((it, i) => {
        if (!inside) return 1;
        let cx = wx + g[i].x + g[i].w / 2;
        let t = Math.abs(px - cx) / (RANGE * g[i].w);
        return t >= 1 ? 1 : 1 + (MAX_SCALE - 1) * (Math.cos(Math.PI * t) + 1) / 2;
    });

    // ease each icon's scale toward its target
    let scales = items.map((it, i) => {
        let c = current.get(it);
        if (!c) { c = {s: 1, tx: 0}; if (DEBUG) global.log(`mdfx new-state ${it._delegate.groupState.appId}`); }
        c.s += (targets[i] - c.s) * k;
        current.set(it, c);
        return c.s;
    });

    // spread neighbours so magnified icons never overlap; the row grows outward from its centre
    let extra = items.map((it, i) => (scales[i] - 1) * g[i].w);
    let total = extra.reduce((p, q) => p + q, 0);
    let before = 0;
    let settled = true;
    items.forEach((it, i) => {
        let tx = before + extra[i] / 2 - total / 2;
        before += extra[i];
        it.set_pivot_point(0.5, 1.0);
        it.set_scale(scales[i], scales[i]);
        it.translation_x = tx;
        if (Math.abs(scales[i] - targets[i]) > 0.002) settled = false;
    });

    syncDots();
    if (DEBUG && (frame++ % 5 === 0)) {
        let box = applet.actor.get_parent();
        let pa = applet.panel ? applet.panel.actor : null;
        global.log(`mdfx px=${px} py=${py} in=${inside} wx=${wx.toFixed(1)} wy=${wy.toFixed(1)} s=[${scales.map(v => v.toFixed(2)).join(',')}] box=${box ? box.translation_y.toFixed(1) + '/' + box.scale_x.toFixed(2) : '-'} op=${pa ? pa.opacity : '-'}`);
    }
    if (!inside && settled) {
        resetAll();
        tickId = 0;
        return GLib.SOURCE_REMOVE;
    }
    return GLib.SOURCE_CONTINUE;
}

function resetAll() {
    let items = applet ? getItems(applet) : Array.from(current.keys());
    for (let it of items) {
        try { it.set_scale(1, 1); it.translation_x = 0; } catch (e) {}
    }
    current.clear();
    geom.clear();
    rowGeom = null;
}

// ---- launch bounce (replaces the window list's small "scale" pulse) ----
function patchAnimate(item) {
    if (patchedProto || !item) return;
    let proto = Object.getPrototypeOf(item._delegate);
    if (!proto || typeof proto.animate !== 'function') return;
    patchedProto = proto;
    originalAnimate = proto.animate;
    proto.animate = function() { bounce(this); };
}

function bounce(group) {
    let icon = group.iconBox;
    if (!icon || group._macBouncing) return;
    group._macBouncing = true;
    let startWindows = group.groupState.metaWindows.length;
    let height = Math.max(16, icon.height) * BOUNCE_HEIGHT;
    let n = 0;
    let done = () => {
        group._macBouncing = false;
        try { icon.translation_y = 0; } catch (e) {}
    };
    let once = () => {
        if (!icon.get_stage()) { done(); return; }
        n++;
        icon.ease({
            translation_y: -height,
            duration: BOUNCE_MS,
            mode: Clutter.AnimationMode.EASE_OUT_QUAD,
            onStopped: finished => {
                if (!finished || !icon.get_stage()) { done(); return; }
                icon.ease({
                    translation_y: 0,
                    duration: BOUNCE_MS,
                    mode: Clutter.AnimationMode.EASE_IN_QUAD,
                    onStopped: finished => {
                        if (!finished) { done(); return; }
                        let opened = group.groupState && group.groupState.metaWindows.length > startWindows;
                        if (n < MAX_BOUNCES && !opened) once(); else done();
                    },
                });
            },
        });
    };
    once();
}
