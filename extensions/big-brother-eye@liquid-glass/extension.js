// Big Brother Eye (liquid-glass-project)
//
// Replaces the menu button's static eye icon with a drawn, living eye:
//   - the pupil follows the pointer anywhere on the screen;
//   - it blinks at random intervals (sometimes twice);
//   - when the pointer stops moving it sweeps left and right like a surveillance camera;
//   - the pupil dilates when the pointer comes near, and the eye narrows when you hover it;
//   - tooltip: BIG BROTHER IS WATCHING YOU.
// Drawn with Cairo in the panel's text colour, so it follows light/dark like the symbolic icon did.
// The menu applet's own icon is kept and put back on disable.
//
// Cost: one short timer; 60 fps only while something moves (blink, pupil travel), 12 fps otherwise,
// and the drawing is skipped when nothing changed.

const St = imports.gi.St;
const GLib = imports.gi.GLib;
const Main = imports.ui.main;
const AppletManager = imports.ui.appletManager;

const MENU_UUID = 'menu@cinnamon.org';
const TOOLTIP = 'BIG BROTHER IS WATCHING YOU';
const FAST_MS = 33, SLOW_MS = 90;
const IDLE_SWEEP_MS = 6000;     // pointer still this long -> surveillance sweep
const SWEEP_MS = 8200, REST_MS = 14000;   // one slow look left-right-left, then a still stare, repeated
const NEAR_PX = 110;            // pointer this close -> pupil dilates

let applet = null, box = null, area = null, savedIcon = null, savedTooltip = null;
let timerId = 0, repaintId = 0;
let st = null;

function rnd(a, b) { return a + Math.random() * (b - a); }

function now() { return GLib.get_monotonic_time() / 1000; }

function newState() {
    let t = now();
    return {
        px: 0, py: 0,           // pupil offset, 16-unit design space
        open: 1,                // lid opening 0..1
        pupil: 1.5,             // pupil radius
        lastPointer: [-1, -1], lastMove: t,
        nextBlink: t + rnd(2500, 6000), blinkT0: 0, blinks: 0,
        drawn: '',
    };
}

function findApplet() {
    let list = AppletManager.getRunningInstancesForUuid(MENU_UUID) || [];
    return list.find(a => a && a._applet_icon_box && a.panel && a.panel.panelPosition === 0) || list[0] || null;
}

// Put our drawing area in the icon box (again, if the menu applet re-set its icon).
function hook() {
    if (!applet || !applet._applet_icon_box) {
        applet = findApplet();
        if (!applet || !applet._applet_icon_box) return false;
        savedTooltip = applet._applet_tooltip_text;
        applet.set_applet_tooltip(TOOLTIP);
    }
    box = applet._applet_icon_box;
    let child = box.get_child();
    if (child === area && area) return true;
    if (child && child !== area) savedIcon = child;
    let size = 16;
    try { size = savedIcon && savedIcon.icon_size > 0 ? savedIcon.icon_size : 16; } catch (e) {}
    size = Math.round(size * global.ui_scale);
    if (!area) {
        area = new St.DrawingArea({ style_class: 'applet-icon', reactive: false, width: size, height: size });
        repaintId = area.connect('repaint', draw);
        area.connect('destroy', () => { area = null; box = null; applet = null; repaintId = 0; });
    }
    area.set_size(size, size);
    box.set_child(area);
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

function draw(a) {
    let cr = a.get_context();
    let [w, h] = a.get_surface_size();
    let s = Math.min(w, h) / 16;
    cr.save();
    cr.translate((w - 16 * s) / 2, (h - 16 * s) / 2);
    cr.scale(s, s);
    let [r, g, b, al] = fgColor();
    cr.setSourceRGBA(r, g, b, al);
    if (st.open < 0.14) {
        // closed: a lid line with a slight downward curve
        cr.setLineWidth(1.5);
        cr.setLineCap(1);   // ROUND
        cr.moveTo(1.4, 8);
        cr.curveTo(5, 9.6, 11, 9.6, 14.6, 8);
        cr.stroke();
    } else {
        almond(cr, st.open);
        cr.clip();
        cr.paint();                                     // the eye white, in the glyph colour
        cr.setOperator(0);                              // CLEAR: cut the iris ring
        cr.arc(8 + st.px, 8 + st.py, 3.1, 0, 2 * Math.PI);
        cr.fill();
        cr.setOperator(2);                              // OVER: the pupil
        cr.setSourceRGBA(r, g, b, al);
        cr.arc(8 + st.px, 8 + st.py, st.pupil, 0, 2 * Math.PI);
        cr.fill();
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

function step() {
    if (!hook()) { timerId = GLib.timeout_add(GLib.PRIORITY_LOW, 1000, tick); return GLib.SOURCE_REMOVE; }
    let t = now();
    let [x, y] = global.get_pointer();
    if (x !== st.lastPointer[0] || y !== st.lastPointer[1]) { st.lastPointer = [x, y]; st.lastMove = t; }

    // where the eye is on screen
    let [ex, ey] = area.get_transformed_position();
    let [ew, eh] = area.get_transformed_size();
    ex += ew / 2; ey += eh / 2;
    let dx = x - ex, dy = y - ey, dist = Math.hypot(dx, dy);
    let hovered = Math.abs(dx) <= ew / 2 + 4 && Math.abs(dy) <= eh / 2 + 4;

    // pupil target: follow the pointer; sweep when it has been still for a while
    let tx, ty;
    let idle = t - st.lastMove - IDLE_SWEEP_MS;
    let phase = idle > 0 ? idle % (SWEEP_MS + REST_MS) : -1;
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
    let near = dist < NEAR_PX;
    let pupilTarget = hovered ? 2.3 : near ? 2.0 : 1.5;

    // blink: close 70 ms, open 100 ms; a narrowed lid while hovered
    let openTarget = hovered ? 0.55 : 1;
    let open = openTarget;
    if (!st.blinkT0 && t >= st.nextBlink) { st.blinkT0 = t; }
    if (st.blinkT0) {
        let bt = t - st.blinkT0;
        if (bt < 70) open = openTarget * (1 - bt / 70);
        else if (bt < 170) open = openTarget * ((bt - 70) / 100);
        else {
            st.blinkT0 = 0;
            st.blinks++;
            let again = st.blinks % 2 === 1 && Math.random() < 0.22;     // sometimes a double blink
            st.nextBlink = t + (again ? 140 : rnd(2600, 7000));
        }
    }

    let k = 0.25;
    st.px += (tx - st.px) * k;
    st.py += (ty - st.py) * k;
    st.pupil += (pupilTarget - st.pupil) * 0.2;
    st.open = open;

    let key = [st.px.toFixed(2), st.py.toFixed(2), st.pupil.toFixed(2), st.open.toFixed(2), fgColor().join()].join('|');
    let moving = key !== st.drawn || st.blinkT0;
    if (key !== st.drawn) { st.drawn = key; area.queue_repaint(); }
    timerId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, moving ? FAST_MS : SLOW_MS, tick);
    return GLib.SOURCE_REMOVE;
}

function init(metadata) {}

function enable() {
    st = newState();
    applet = null;
    // read-only probe for scripts/test-eye.sh
    global.__lgEyeProbe = () => st ? `px=${st.px.toFixed(1)} py=${st.py.toFixed(1)} open=${st.open.toFixed(2)} pupil=${st.pupil.toFixed(2)}` : 'no state';
    timerId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 500, tick);
}

function disable() {
    if (timerId) { GLib.source_remove(timerId); timerId = 0; }
    delete global.__lgEyeProbe;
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
