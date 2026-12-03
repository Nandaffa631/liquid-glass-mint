// Glass Widgets (liquid-glass-project): light desktop widgets in the Liquid Glass style.
// One desklet, several instances; each instance is one widget kind (right-click -> Configure):
//   clock     time and date (updates once a minute through Cinnamon's wall clock)
//   calendar  this month, today marked (redrawn when the date changes)
//   system    CPU %, RAM used, GPU and CPU temperature (reads /proc and /sys every 3 s)
//   music     now playing from any MPRIS player, with previous / play-pause / next (D-Bus, every 3 s)
//   localsend drop files on it (or click it) to send them with LocalSend. Cinnamon does not hand dropped
//             files to desklets, so the card writes where it is on screen to ~/.cache/glass-widgets/localsend.json
//             and the helper glass-localsend-drop puts a drop target exactly over it while a drag is going on.
// Runs inside the Cinnamon process: no extra program, no web engine. Colours come from the theme
// (.lg-widget* classes in LiquidGlass-Dark / LiquidGlass-Light), so it follows light and dark mode.
const Desklet = imports.ui.desklet;
const Settings = imports.ui.settings;
const St = imports.gi.St;
const Gio = imports.gi.Gio;
const GLib = imports.gi.GLib;
const Clutter = imports.gi.Clutter;
const CinnamonDesktop = imports.gi.CinnamonDesktop;
const Util = imports.misc.util;

const EDITOR = GLib.get_home_dir() + '/.local/bin/glass-widgets-editor';
const LS_HELPER = GLib.get_home_dir() + '/.local/bin/glass-localsend-drop';
const MINITRUE = GLib.get_home_dir() + '/.local/bin/ministry-of-truth';
const LS_RECTS = GLib.get_user_cache_dir() + '/glass-widgets/localsend.json';

const decoder = new TextDecoder();

function readText(path) {
    try {
        let [ok, bytes] = GLib.file_get_contents(path);
        return ok ? decoder.decode(bytes) : null;
    } catch (e) {
        return null;
    }
}

// ---- local eye geometry (pure Cairo; safe fallback keeps the old drawEye) ----
// Cinnamon local-file import: add THIS desklet's own directory to the module search path,
// then `imports` the pure module. Keyframes JSON is read with GLib + JSON.parse (no Cinnamon
// dependency inside eyeGeometry.js). See `_eyeGeom()`.
let _eyeGeom = undefined;     // cached module or null
let _eyeKF = undefined;       // cached keyframes or null
let _eyeGeomLogged = false;
const EYE_DIR = GLib.get_home_dir() + '/.local/share/cinnamon/desklets/glass-widgets@liquid-glass';
function _eyeGeomLoad(dir) {
    if (_eyeGeom !== undefined) return _eyeGeom;
    try {
        let base = dir || EYE_DIR;
        // exact local-import lines (Cinnamon `imports`):
        imports.searchPath.push(base);                                 // add desklet dir to module search path
        _eyeGeom = imports.eyeGeometry || imports['eye-geometry'];     // `imports` the pure module `eyeGeometry.js`
        // fall back to the repo copy if not installed
        if (!_eyeGeom) { imports.searchPath.push(base); _eyeGeom = imports.eyeGeometry || imports['eye-geometry']; }
    } catch (e) { _eyeGeom = null; _eyeLogOnce(e); }
    if (_eyeKF === undefined) {
        _eyeKF = null;
        let raw = readText((dir || EYE_DIR) + '/eye-keyframes.json') || readText(EYE_DIR + '/eye-keyframes.json');
        if (raw) { try { _eyeKF = JSON.parse(raw); } catch (e) { _eyeLogOnce(e); _eyeKF = null; } }
    }
    return _eyeGeom;
}
function _eyeLogOnce(e) { if (!_eyeGeomLogged) { _eyeGeomLogged = true; try { global.logError('minitru eye: using legacy, reason: ' + e); } catch (_) {} } }

function findHwmon(name) {
    // /sys/class/hwmon/hwmonN/name == name  ->  that directory
    for (let i = 0; i < 16; i++) {
        let dir = '/sys/class/hwmon/hwmon' + i;
        let n = readText(dir + '/name');
        if (n === null) continue;
        if (n.trim() === name) return dir;
    }
    return null;
}

// ---- living eye (Ministry of Truth) ----
// The minitrue eye from the user's sketch: a lens-shaped eye with a spiked crown, two horn
// lashes at the corners and a thick iris ring. It borrows the Big Brother Eye's behaviour
// (pupil follows the pointer, blink, idle surveillance sweep, hover squint) and adds the
// sketch's own states: a pink "happy" squint with a visible shake while an answer streams,
// and a 60% chance of blinking instead of a blink every time.
const MT_STATE = GLib.get_user_cache_dir() + '/ministry-of-truth/state.json';

const BLINK_CHANCE = 0.69;          // minitru blink chance per scheduled check (was 0.60)
const BLINK_MIN_MS = 1800;          // minitru scheduled-blink interval (faster than the menu eye)
const BLINK_MAX_MS = 4200;
const GAZE_LERP = 0.15;            // current gaze lerps toward target ~0.15/frame @60fps
const PX_RANGE = 55;               // pointer-distance -> gaze scale
const GAZE_PX = 2.3, GAZE_PY = 1.8;
function eyeNow() { return GLib.get_monotonic_time() / 1000; }
function eyeRnd(a, b) { return a + Math.random() * (b - a); }
function eyeClamp01(x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
function eyeSmooth(x) { x = eyeClamp01(x); return x * x * (3 - 2 * x); }
function eyeLerp(a, b, k) { return a + (b - a) * k; }

// Lens outline, vertically squashed by the lid opening. Pointed corners, round top/bottom.
function eyeLens(cr, o) {
    let h = 4.6 * o;
    cr.moveTo(1.2, 8);
    cr.curveTo(3.0, 8 - 0.70 * h, 5.6, 8 - h, 8, 8 - h);
    cr.curveTo(10.4, 8 - h, 13.0, 8 - 0.70 * h, 14.8, 8);
    cr.curveTo(13.0, 8 + 0.70 * h, 10.4, 8 + h, 8, 8 + h);
    cr.curveTo(5.6, 8 + h, 3.0, 8 + 0.70 * h, 1.2, 8);
    cr.closePath();
}

// The three triangular spikes on the upper lid (one tall, two small), rooted ON the lid
// contour and breathing very slightly so the "eye kohl" the sketch says is free to animate
// feels alive. `drop` moves the whole crown down with the upper lid during a blink or a
// squint, so the lashes follow the eye exactly as in the sketch. While happy (`k` = happy
// 0..1, smoothed by eyeSmooth), each spike is NOT lifted off the eye: it morphs, rooted on
// the same contour, into a curved lash stroke attached to the top of the happy dome. The
// triangular spike fades out as the curved lash fades in, so the blend is smooth and nothing
// floats above the eye. `col` = [r,g,b,a] source colour for the two halves of the morph.
function eyeCrown(cr, happy, breathe, drop, col) {
    cr.save();
    cr.translate(0, drop || 0);
    let k = eyeSmooth(eyeClamp01(happy));
    let b = breathe || 0;
    let [r, g, bl, a] = col || [1, 1, 1, 1];

    // Human-made hand-drawn ink, kept tiny and *static*: every nudge below is a constant
    // baked into the coordinates, never Math.random and never re-rolled per frame, so nothing
    // jitters. The smooth existing motion (`breathe`, `drop`, and the `k` happy morph) is
    // untouched, as are colours, timing and the open->happy crossfade. The 3 spikes are no
    // longer perfectly symmetric: bases, lengths, tips and angles vary a hair; the happy
    // lashes bend a little more like ink and get slight per-lash line-width variation; every
    // base stays rooted on the lid contour / happy dome so lashes read as part of the eye;
    // nudges are small enough to stay readable at 38 px.

    // open state: filled triangular spikes rooted on the lid, fading out as k -> 1
    let triA = a * (1 - k);
    if (triA > 0.002) {
        cr.setSourceRGBA(r, g, bl, triA);
        // base + tip rise onto the dome with k while the triangle fades into the curved lash
        let cb = eyeLerp(3.15, 6.90, k), ct = eyeLerp(1.15, 5.45, k);

        // centre spike (tallest): base a hair wider on the right + lower on the right,
        // left base a hair higher, tip drifts a hair right + up, a hair longer; rooted on the lid
        cr.moveTo(8 - 0.72, cb + 0.03);
        cr.lineTo(8 + 0.05, ct - 0.06 * b - 0.05);
        cr.lineTo(8 + 0.80, cb - 0.02);
        cr.closePath();
        cr.fill();

        // left side spike: root nudged in, base a hair wider inside, tip a hair longer + leaning
        let lx = 8 - (2.75 + 0.04 * b) + 0.03;
        let lsb = eyeLerp(3.80, 7.55, k) + 0.02;
        let ltip = eyeLerp(2.85, 6.30, k) + 0.05;
        cr.moveTo(lx - 0.40, lsb);
        cr.lineTo(lx + 0.04, ltip - 0.06 * b);
        cr.lineTo(lx + 0.44, lsb - 0.02);
        cr.closePath();
        cr.fill();

        // right side spike: slightly different from the left (not a perfect mirror)
        let rx = 8 + (2.75 + 0.04 * b) - 0.02;
        let rsb = eyeLerp(3.80, 7.55, k) - 0.02;
        let rtip = eyeLerp(2.85, 6.30, k) - 0.04;
        cr.moveTo(rx - 0.39, rsb + 0.02);
        cr.lineTo(rx - 0.03, rtip - 0.06 * b);
        cr.lineTo(rx + 0.43, rsb);
        cr.closePath();
        cr.fill();
    }

    // happy state: three curved lash strokes attached to the top of the dome, fading in with k
    let curA = a * k;
    if (curA > 0.002) {
        cr.setSourceRGBA(r, g, bl, curA);
        cr.setLineCap(1);   // round ink tips; width varies slightly per lash

        // centre lash: rooted at the dome top, an ink-like bow; controls a hair asymmetric,
        // a hair stronger curve than a symmetric bow, tip a hair off centre + rooted a hair
        let cy = 6.90;
        cr.setLineWidth(0.58);
        cr.moveTo(8 + 0.02, cy + 0.02);
        cr.curveTo(8 - 0.52, cy - 0.78, 8 + 0.36, cy - 0.62, 8 + 0.06, cy - 1.52);
        cr.stroke();

        // left side lash: rooted on the dome shoulder, sweeping up and out, ink-bent a little
        let lx = 8 - 2.75 + 0.03, lsy = 7.55 + 0.02;
        cr.setLineWidth(0.55);
        cr.moveTo(lx, lsy);
        cr.curveTo(lx - 0.12, lsy - 0.55, lx - 0.57, lsy - 1.00, lx - 0.95, lsy - 1.30);
        cr.stroke();

        // right side lash: slightly different root / length / bend than the left
        let rx = 8 + 2.75 - 0.02, rsy = 7.55 - 0.02;
        cr.setLineWidth(0.64);
        cr.moveTo(rx, rsy);
        cr.curveTo(rx + 0.17, rsy - 0.55, rx + 0.58, rsy - 1.00, rx + 0.94, rsy - 1.21);
        cr.stroke();
    }
    cr.restore();
}

// Two curved horn lashes at each outer corner, like the sketch. They are rooted at the
// corner (bases inside the contour, covered by the eye body, so they read as part of the
// eye), flare out and up when happy, and twitch a little with the idle breathing motion.
// While happy (`k` = happy 0..1, smoothed by eyeSmooth) the roots stay attached at the ends
// of the happy dome and flare outward. `drop` lets them droop slightly with the lid on a
// blink without leaving the eye corners.
function eyeHorns(cr, happy, twitch, breathe, drop) {
    cr.save();
    cr.translate(0, (drop || 0) * 0.18);
    let k = eyeSmooth(eyeClamp01(happy));
    let lift = 0.50 * k;
    let attach = 0.65 * k;        // root slides inward onto the happy dome's end
    let sink = 1.00 * k;          // ...and down onto the dome corner
    // Human-made hand-drawn ink: a tiny baked-in static asymmetry so the two horns per
    // corner are not perfectly identical and left/right corners are not perfect mirrors;
    // nothing is random per frame, the smooth twitch/breathe motion and `k` flaring are
    // untouched, and roots stay at the corner (attached, flaring outward when happy).
    // Kept small to stay readable at 38 px.
    for (let s of [-1, 1]) {
        let L = s < 0;
        let d = s * (0.10 + 0.12 * twitch + 0.07 * (breathe || 0));
        let ox = -s * attach, oy = sink;
        let rootX = L ? 0.03 : -0.02;         // root nudged a hair
        let rootY = L ? -0.02 : 0.02;
        // upper horn: slight per-corner length / outward / angle / thickness variation
        let uLen = L ? 0.05 : -0.03;          // tip a hair longer / shorter
        let uOut = L ? 0.03 : -0.02;          // tip a hair more / less outward
        let uTilt = L ? -0.02 : 0.03;         // slight sweep angle
        let uW = L ? 0.03 : -0.02;            // slight thickness change
        // lower horn: slight per-corner + not-identical-to-upper variation
        let lLen = L ? 0.04 : -0.02;
        let lOut = L ? -0.02 : 0.03;
        let lW = L ? -0.02 : 0.02;
        // upper horn lash: rooted at the corner, sweeping up and out; flares outward when happy
        cr.moveTo(8 + s * 6.15 + ox + rootX, 7.55 + oy + rootY);
        cr.curveTo(8 + s * (6.9 + d) + ox + rootX + uTilt, 6.55 - lift + oy + rootY,
                   8 + s * (7.35 + d) + ox + uTilt, 5.35 - lift + oy,
                   8 + s * (7.55 + d + attach) + ox + s * uOut, 4.15 - lift + oy - uLen);
        cr.curveTo(8 + s * (7.05 + d) + ox + uW, 5.35 - lift * 0.8 + oy + uW * 0.5,
                   8 + s * 6.55 + ox + rootX + uW, 6.45 + oy + rootY,
                   8 + s * 6.15 + ox + rootX, 7.35 + oy + rootY);
        cr.closePath();
        cr.fill();
        // lower horn lash: rooted at the corner, sweeping down and out; flares outward when happy
        cr.moveTo(8 + s * 6.45 + ox + rootX, 8.35 + oy + rootY);
        cr.curveTo(8 + s * 7.0 + ox + rootX + lW, 8.95 + oy + rootY,
                   8 + s * 7.3 + ox, 9.65 + oy,
                   8 + s * (7.45 + attach) + ox + s * lOut, 10.35 + oy - lift * 0.5 + lLen);
        cr.curveTo(8 + s * 6.95 + ox + lW, 9.75 + oy, 8 + s * 6.55 + ox + rootX + lW, 9.10 + oy + rootY,
                   8 + s * 6.30 + ox + rootX, 8.50 + oy + rootY);
        cr.closePath();
        cr.fill();
    }
    cr.restore();
}

// Closed happy face from the sketch: a dome lid, a thin lower lid and the iris squeezed into
// a small oval. Drawn on top of the normal (already squashed) eye and faded in by `k`.
function eyeHappyFace(cr, k) {
    cr.save();
    cr.setLineWidth(1.25);
    cr.setLineCap(1);
    // Hand-drawn wobble: constant tiny nudges baked into coordinates, never random; still a
    // closed happy eye, still faded in by `k` by the caller. The original symmetric curves
    // are split into two halves at their exact midpoint and nudged a hair so the dome and
    // lower lid read as ink strokes rather than machine-perfect arcs. Line widths unchanged.
    // dome lid, left + right half, slightly different bow + endpoints
    cr.moveTo(2.18, 9.22);                                 // left end, hair in + low
    cr.curveTo(3.38, 7.70, 5.70, 6.95, 8.00, 6.96);        // left half, tiny wobble
    cr.curveTo(10.32, 6.94, 12.62, 7.72, 13.82, 9.20);     // right half, slightly different bow
    cr.stroke();
    cr.setLineWidth(0.75);
    // thin lower lid, left + right half, hair asymmetric + slight mid sag
    cr.moveTo(2.72, 9.22);                                 // hair in
    cr.curveTo(3.96, 10.36, 5.98, 10.43, 8.01, 10.44);     // left half, slight sag
    cr.curveTo(10.03, 10.43, 12.06, 10.36, 13.28, 9.18);   // right half, slight asymmetry
    cr.stroke();
    cr.save();
    cr.translate(8, 7.9);
    cr.scale(1.35, 0.42);
    // squeezed iris: a slightly wobbly closed oval instead of a perfect arc; still filled.
    // Original unit-circle scaled ellipse re-drawn with tiny constant control-point wobble.
    cr.moveTo(0.99, 0.03);
    cr.curveTo(1.00, 0.53, 0.54, 1.03, 0.01, 1.00);        // right + bottom-right
    cr.curveTo(-0.52, 0.98, -1.01, 0.52, -0.98, -0.02);    // bottom-left + left
    cr.curveTo(-0.96, -0.50, -0.53, -1.01, 0.02, -0.99);   // top-left + top
    cr.curveTo(0.55, -0.97, 1.00, -0.50, 0.99, 0.03);      // top-right + right
    cr.closePath();
    cr.restore();
    cr.fill();
    cr.restore();
}

// smooth close, short hold, smooth open; a tired blink is slower and holds the lid down longer
function eyeBlink(bt, lazy) {
    let close = 90 + 60 * lazy, hold = 50 + 70 * lazy, open = 150 + 100 * lazy;
    if (bt < close) return 1 - eyeSmooth(bt / close);
    if (bt < close + hold) return 0;
    if (bt < close + hold + open) return eyeSmooth((bt - close - hold) / open);
    return 1;
}

class GlassWidgets extends Desklet.Desklet {
    constructor(metadata, deskletId) {
        super(metadata, deskletId);
        this.kind = 'clock';
        this.timers = [];
        this.sigs = [];
        this.settings = new Settings.DeskletSettings(this, metadata.uuid, deskletId);
        this.settings.bind('kind', 'kind', () => this.build());
        // positions are edited in the Widgets app, not by dragging on the desktop
        if (this._draggable) this._draggable.inhibit = true;
        this._menu.addAction('Edit widgets…', () => Util.spawn([EDITOR]));
        this.build();
    }

    // ---- lifecycle ----
    clearTimers() {
        for (let id of this.timers) GLib.source_remove(id);
        this.timers = [];
        for (let [obj, id] of this.sigs) { try { obj.disconnect(id); } catch (e) {} }
        this.sigs = [];
    }

    every(ms, fn) {
        fn();
        this.timers.push(GLib.timeout_add(GLib.PRIORITY_LOW, ms, () => { fn(); return GLib.SOURCE_CONTINUE; }));
    }

    on_desklet_removed() {
        this.clearTimers();
        this.writeRect(null);
    }

    build() {
        this.clearTimers();
        this.eyeArea = null;
        this.eyeState = null;
        let box = new St.BoxLayout({vertical: true, style_class: 'lg-widget lg-widget-' + this.kind});
        this.box = box;
        if (this.kind === 'calendar') this.buildCalendar(box);
        else if (this.kind === 'system') this.buildSystem(box);
        else if (this.kind === 'music') this.buildMusic(box);
        else if (this.kind === 'localsend') this.buildLocalSend(box);
        else if (this.kind === 'ai') this.buildAI(box);
        else this.buildClock(box);
        if (this.kind !== 'localsend') this.writeRect(null);
        this.setContent(box);
    }

    label(text, cls, parent) {
        let l = new St.Label({text: text || '', style_class: cls});
        if (parent) parent.add_child(l);
        return l;
    }

    // ---- Ministry of Truth ----
    // Not a background service: this card starts the bar when clicked, and the bar quits when it loses
    // focus. Ollama drops minitrue from RAM a few minutes after the last question.
    buildAI(box) {
        let btn = new St.Button({reactive: true, track_hover: true, x_expand: true, style: 'padding: 0;'});
        let row = new St.BoxLayout({style: 'spacing: 14px;', x_expand: true});
        row.set_width(260);

        let tile = new St.Bin({x_align: Clutter.ActorAlign.CENTER, y_align: Clutter.ActorAlign.CENTER,
                               style: 'width: 44px; height: 44px; border-radius: 12px; background-color: rgba(255,255,255,0.10);'});
        let area = new St.DrawingArea({width: 38, height: 38, reactive: true, track_hover: true});
        this.eyeArea = area;
        this.eyeState = {
            open: 1, px: 0, py: 0, hover: 0,
            nextBlink: eyeNow() + eyeRnd(BLINK_MIN_MS, BLINK_MAX_MS), blinkT0: 0,
            glare: 0, glareFrom: 0, glareTo: 0, glareT0: 0, glareDur: 1, glareReleaseAt: 0,
            happy: 0, happyTarget: 0, happyUntil: 0, busy: false,
            shakeX: 0, shakeY: 0, shakeR: 0,
            nextStateCheck: 0,
            lastTick: eyeNow(), lastPointer: [0, 0], lastMove: eyeNow(),
        };
        area.connect('repaint', a => this.drawEye(a));
        tile.set_child(area);
        row.add_child(tile);

        let text = new St.BoxLayout({vertical: true, y_align: Clutter.ActorAlign.CENTER, x_expand: true});
        this.label('MINISTRY OF TRUTH', 'lg-widget-title', text).style = 'font-size: 7.5pt; letter-spacing: 0.5px;';
        this.label('minitrue', 'lg-widget-value', text).style = 'font-size: 11pt; padding-top: 1px;';
        this.label('Click to ask · local', 'lg-widget-sub', text);
        row.add_child(text);

        btn.set_child(row);
        btn.connect('clicked', () => {
            // A short pink "happy" pop is the click feedback; the app then drives the same face
            // for as long as it is streaming an answer.
            if (this.eyeState) this.eyeState.happyUntil = eyeNow() + 900;
            Util.spawn([MINITRUE, '--bar']);
        });
        box.add_child(btn);
        this.timers.push(GLib.timeout_add(GLib.PRIORITY_DEFAULT, 40, () => this.tickEye()));
    }

    eyeGlare(to, ms) {
        let st = this.eyeState;
        if (!st) return;
        st.glareFrom = st.glare;
        st.glareTo = to;
        st.glareT0 = eyeNow();
        st.glareDur = Math.max(1, ms);
        if (to > 0.5) st.nextBlink = eyeNow() + BLINK_MAX_MS;
    }

    tickEye() {
        let st = this.eyeState, area = this.eyeArea;
        if (!st || !area) return GLib.SOURCE_CONTINUE;
        try {
            let t = eyeNow();
            let dt = Math.min(100, Math.max(1, t - st.lastTick));
            st.lastTick = t;

            // Poll the app's tiny state file: busy means "an answer is streaming", which is the
            // sketch's cue for the pink happy face and the shake. The pid check makes a file
            // left behind by a killed bar harmless.
            if (t >= st.nextStateCheck) {
                st.nextStateCheck = t + 500;
                st.busy = false;
                let raw = readText(MT_STATE);
                if (raw) {
                    try {
                        let d = JSON.parse(raw);
                        if (d && d.busy && d.pid) {
                            st.busy = GLib.file_test('/proc/' + d.pid, GLib.FileTest.EXISTS);
                        }
                    } catch (e) {}
                }
            }
            st.happyTarget = (st.busy || t < st.happyUntil) ? 1 : 0;
            st.happy += (st.happyTarget - st.happy) * (1 - Math.exp(-dt / 240));

            // 60% chance of blinking: the sketch's rule, so it sometimes skips a scheduled blink.
            if (st.happy < 0.5 && !st.blinkT0 && t >= st.nextBlink) {
                if (Math.random() < BLINK_CHANCE) st.blinkT0 = t;
                else st.nextBlink = t + eyeRnd(900, 2200);
            }
            let blink = st.blinkT0 ? eyeBlink(t - st.blinkT0, 0) : 1;
            if (st.blinkT0 && t - st.blinkT0 > 400) {
                st.blinkT0 = 0;
                st.nextBlink = t + eyeRnd(2200, 6000);
            }

            if (st.glareT0) {
                let k = (t - st.glareT0) / st.glareDur;
                st.glare = st.glareFrom + (st.glareTo - st.glareFrom) * eyeSmooth(k);
                if (k >= 1) { st.glare = st.glareTo; st.glareT0 = 0; }
            }
            if (st.glareReleaseAt && t >= st.glareReleaseAt) {
                st.glareReleaseAt = 0;
                this.eyeGlare(0, 420);
            }

            let [gx, gy] = global.get_pointer();
            if (gx !== st.lastPointer[0] || gy !== st.lastPointer[1]) {
                st.lastPointer = [gx, gy];
                st.lastMove = t;
            }
            let [ax, ay] = area.get_transformed_position();
            let [aw, ah] = area.get_transformed_size();
            let cx = ax + aw / 2, cy = ay + ah / 2;
            let tx, ty;
            if (t - st.lastMove > 2600) {          // idle: slow surveillance sweep
                tx = Math.sin(t / 950) * 1.9;
                ty = Math.sin(t / 1900) * 0.45;
            } else {
                tx = Math.max(-2.3, Math.min(2.3, (gx - cx) / 55));
                ty = Math.max(-1.8, Math.min(1.8, (gy - cy) / 55));
            }
            // Smooth: time-based equivalent of a 0.15 lerp per 60 fps frame, so the gaze feels
            // identical at any tick rate and never jumps. Tracking tunables live at the top of
            // eyeGeometry.js (single source of truth); fall back to the local constant if the
            // module is unavailable.
            let gm = _eyeGeomLoad(this.metadata ? this.metadata.path : null);
            let k = gm && typeof gm.gazeAlpha === 'function' ? gm.gazeAlpha(dt) : GAZE_LERP;
            st.px += (tx - st.px) * k;
            st.py += (ty - st.py) * k;
            if (st.gazeX === undefined) { st.gazeX = 0; st.gazeY = 0; }
            let txN = Math.max(-1, Math.min(1, tx / GAZE_PX));
            let tyN = Math.max(-1, Math.min(1, ty / GAZE_PY));
            st.gazeX += (txN - st.gazeX) * k;
            st.gazeY += (tyN - st.gazeY) * k;

            let ht = area.hover ? 1 : 0;
            st.hover += (ht - st.hover) * (1 - Math.exp(-dt / 110));

            // The sketch's "visible shaking" while the happy face is up. Slow enough to read at
            // 25 fps, big enough to notice on a 38 px tile.
            st.shakeX = Math.sin(t / 70) * 0.75 * st.happy;
            st.shakeY = Math.cos(t / 95) * 0.35 * st.happy;
            st.shakeR = Math.sin(t / 110) * 0.03 * st.happy;

            st.open = Math.max(0, Math.min(1,
                (1 - 0.26 * st.hover) * (1 - 0.72 * st.glare))) * blink;
            st.open *= (1 - 0.90 * st.happy);
            area.queue_repaint();
        } catch (e) {
            return GLib.SOURCE_REMOVE;
        }
        return GLib.SOURCE_CONTINUE;
    }

    // NEW geometry: pure-Cairo drawMinitruEye; falls back to drawEyeLegacy on ANY error.
    drawEye(a) {
        let st = this.eyeState;
        try {
            let G = _eyeGeomLoad(this.metadata ? this.metadata.path : null);
            let kf = _eyeKF && _eyeKF.minitru ? _eyeKF.minitru : null;
            if (!G || !kf || typeof G.drawMinitruEye !== 'function' || !kf.frames || !kf.frames.length)
                return this.drawEyeLegacy(a);
            let cr = a.get_context(); let [w, h] = a.get_surface_size();
            let vw = kf.viewBox ? kf.viewBox[2] : 120, vh = kf.viewBox ? kf.viewBox[3] : 50;
            let scale = Math.min(w / vw, h / vh); if (!(scale > 0)) scale = 1;
            let happy = st ? G.clamp01(st.happy || 0) : 0;
            let open = st ? G.clamp01(st.open == null ? 1 : st.open) : 1;
            // base keyframe = smooth blend normal -> happy1..4 by `happy`; tracking kept
            let base = G.minitruHappyFrame(kf.frames, happy);
            // BLINK: eyelid close factor `open` (0..1). Keep it out of ornaments; squash lids.
            let frame = { name: base.name, xs: base.xs, sharp: base.sharp || [], params: base.params,
                          fill: base.fill, strokeColor: base.strokeColor, stroke: base.stroke,
                          upper: base.upper.slice(), lower: base.lower.slice(), pupil: base.pupil };
            // apply blink eyelid close: lower lid rises / upper dips by (1-open)
            let close = (1 - open) * 8 * (happy > 0.5 ? 0 : 1);
            for (let i = 0; i < frame.lower.length; i++) frame.lower[i] = frame.lower[i] - close;
            // happy keyframes already handle pink/arch; keep tracking on pupil
            if (frame.pupil) frame.pupil = { x: frame.pupil.x, y: frame.pupil.y + (1 - open) * 4, r: frame.pupil.r };
            let cx = (vw * scale) / 2, cy = (vh * scale) / 2;
            cr.save();
            // SHAKE offset: translate before drawing (only while happy/answering); tracking stays pupil-only
            if (st && happy > 0.001) { cr.translate(st.shakeX || 0, st.shakeY || 0); cr.translate(cx, cy); cr.rotate(st.shakeR || 0); cr.translate(-cx, -cy); }
            // TRACKING: move only the pupil, not the whole eye
            G.drawMinitruEye(cr, frame, { scaleX: scale, scaleY: scale,
                                          ox: (w - vw * scale) / 2, oy: (h - vh * scale) / 2,
                                          gazeX: st ? (st.gazeX || 0) : 0, gazeY: st ? (st.gazeY || 0) : 0,
                                          happy: happy,
                                          pupilDx: 0, pupilDy: 0,
                                          drawPupil: !(st && happy > 0.5 && open < 0.14) });
            cr.restore();
            if (cr.$dispose) cr.$dispose();
        } catch (e) {
            _eyeLogOnce(e);
            try { return this.drawEyeLegacy(a); } catch (_) {}
        }
    }

    drawEyeLegacy(a) {
        let st = this.eyeState;
        if (!st) return;
        let cr = a.get_context();
        let [w, h] = a.get_surface_size();
        let s = Math.min(w, h) / 16;
        let fg;
        try {
            let c = a.get_theme_node().get_foreground_color();
            fg = [c.red / 255, c.green / 255, c.blue / 255, c.alpha / 255];
        } catch (e) {
            fg = [0.95, 0.95, 0.97, 1];
        }
        let [r, g, b, al] = fg;
        let happy = st.happy;
        let mix = st.glare * (1 - happy);           // happy wins over the red glare

        // white -> pink for the happy face, then pink -> red for the angry glare
        let hr = r + (1.00 - r) * happy, hg = g + (0.42 - g) * happy, hb = b + (0.66 - b) * happy;
        let er = hr + (1.00 - hr) * mix, eg = hg + (0.16 - hg) * mix, eb = hb + (0.06 - hb) * mix;
        let ea = al + (Math.max(al, 0.95) - al) * Math.max(happy, mix);
        let twitch = Math.sin(eyeNow() / 900);
        let breathe = Math.sin(eyeNow() / 1300);

        cr.save();
        cr.translate((w - 16 * s) / 2, (h - 16 * s) / 2);
        cr.scale(s, s);
        if (happy > 0.001) {
            // the sketch's visible shake, in design units
            cr.translate(st.shakeX, st.shakeY);
            cr.translate(8, 8);
            cr.rotate(st.shakeR);
            cr.translate(-8, -8);
        }
        cr.setSourceRGBA(er, eg, eb, ea);
        cr.setLineWidth(1.15);
        cr.setLineCap(1);

        // `lidDrop` lets the lashes follow the upper lid on a blink/squint, exactly as in
        // the sketch; the lashes are rooted on the eye contour so they read as part of the eye
        let lidDrop = (1 - st.open) * 5.2 * (1 - happy);
        // open/blink: drawn first, rooted on the contour (the eye body covers the bases);
        // happy: drawn again on top below so nothing is hidden behind the dome
        let onTop = happy > 0.001;
        let lashes = () => {
            cr.setSourceRGBA(er, eg, eb, ea);
            eyeCrown(cr, happy, breathe, lidDrop, [er, eg, eb, ea]);
            eyeHorns(cr, happy, twitch, breathe, lidDrop);
        };
        if (!onTop) lashes();

        if (st.open < 0.14) {
            // closed (or blinking) normal eye: a lid line with a slight downward curve;
            // faded out while happy so the clean closed dome is what remains
            cr.setSourceRGBA(er, eg, eb, ea * (1 - happy));
            cr.setLineWidth(1.5);
            cr.moveTo(1.4, 8);
            cr.curveTo(5, 9.6, 11, 9.6, 14.6, 8);
            cr.stroke();
        } else {
            cr.save();
            // the happy squint also squashes the whole eye vertically, as in the sketch
            if (happy > 0.001) {
                cr.translate(8, 8);
                cr.scale(1 + 0.05 * happy, 1 - 0.30 * happy);
                cr.translate(-8, -8);
            }
            if (mix > 0.001) {
                // angry brow: tilt the whole eye a little and shrink it to stay inside the box
                cr.translate(8, 8);
                cr.rotate(0.17 * mix);
                cr.scale(1 - 0.07 * mix, 1 - 0.14 * mix);
                cr.translate(-8, -8);
            }
            if (mix > 0.02) {
                // hot halo, so the glare reads as a glow rather than recoloured panel text
                eyeLens(cr, st.open);
                cr.setSourceRGBA(er, eg, eb, 0.40 * ea * mix);
                cr.setLineWidth(1.6);
                cr.stroke();
                cr.newPath();
            }
            eyeLens(cr, st.open);
            cr.clip();
            cr.setSourceRGBA(er, eg, eb, ea);
            cr.paint();                                     // the eye white
            // The normal ring and pupil are always drawn underneath, so the angry overlay can
            // simply fade in and out without a colour pop at the ends of the glare.
            cr.setOperator(0);                              // CLEAR: cut the iris ring
            cr.save();
            cr.translate(8 + st.px, 8 + st.py);
            cr.scale(1 + 0.10 * happy, 1 - 0.45 * happy);
            cr.arc(0, 0, 3.0, 0, 2 * Math.PI);
            cr.fill();
            cr.restore();
            cr.setOperator(2);                              // OVER: the pupil
            cr.setSourceRGBA(r, g, b, al);
            cr.save();
            cr.translate(8 + st.px, 8 + st.py);
            cr.scale(1 + 0.10 * happy, 1 - 0.55 * happy);
            cr.arc(0, 0, 1.35, 0, 2 * Math.PI);
            cr.fill();
            cr.restore();
            if (mix > 0.02) {
                // Bill Cipher enraged: deep red iris and a sharp vertical slit
                let ka = ea * mix;
                cr.setSourceRGBA(0.34 * er, 0.05, 0.03, ka);
                cr.arc(8 + st.px, 8 + st.py, 3.0, 0, 2 * Math.PI);
                cr.fill();
                cr.save();
                cr.translate(8 + st.px, 8 + st.py);
                cr.scale(1.35 * (1 - 0.68 * mix), 1.35 * (1 + 0.60 * mix));
                cr.setSourceRGBA(0.02, 0, 0, ka);
                cr.arc(0, 0, 1, 0, 2 * Math.PI);
                cr.fill();
                cr.restore();
            }
            cr.restore();                                   // back to the 16-unit space, unclipped
            if (st.open > 0.30 && happy < 0.5) {
                // the sketch's second, inner rim along the bottom lid
                cr.newPath();
                cr.setSourceRGBA(er, eg, eb, 0.80 * ea);
                cr.setLineWidth(0.55);
                cr.moveTo(2.5, 9.1);
                cr.curveTo(5.0, 11.3, 11.0, 11.3, 13.5, 9.1);
                cr.stroke();
            }
            if (mix > 0.02) {
                // heavy angry brow over the narrowed eye
                cr.newPath();
                cr.setSourceRGBA(er, eg, eb, ea * st.glare);
                cr.setLineWidth(1.5);
                cr.setLineCap(1);
                cr.moveTo(1.9, 3.0);
                cr.curveTo(5.4, 3.2, 10.6, 3.9, 14.2, 4.9);
                cr.stroke();
            }
        }

        // closed happy face from the sketch, faded in as `happy` rises
        if (happy > 0.35) {
            let k = eyeSmooth((happy - 0.35) / 0.65);
            cr.setSourceRGBA(er, eg, eb, ea * k);
            eyeHappyFace(cr, k);
        }

        // happy: lashes on top, attached to the dome/corners, morphed in place (never detached)
        if (onTop) lashes();

        cr.restore();
        cr.$dispose();
    }

    // ---- LocalSend ----
    buildLocalSend(box) {
        let btn = new St.Button({reactive: true, track_hover: true, x_expand: true, style: 'padding: 0;'});
        let row = new St.BoxLayout({style: 'spacing: 14px;'});
        row.add_child(new St.Icon({icon_name: 'org.localsend.localsend_app', icon_type: St.IconType.FULLCOLOR,
                                   icon_size: 44, y_align: Clutter.ActorAlign.CENTER}));
        let text = new St.BoxLayout({vertical: true, y_align: Clutter.ActorAlign.CENTER, x_expand: true});
        this.label('LOCALSEND', 'lg-widget-title', text);
        this.label('Drop files to send', 'lg-widget-value', text).style = 'font-size: 11pt; padding-top: 1px;';
        this.label('or click to choose', 'lg-widget-sub', text);
        row.add_child(text);
        btn.set_child(row);
        btn.connect('clicked', () => Util.spawn([LS_HELPER, '--choose']));
        box.add_child(btn);
        // tell the drop helper where this card is (also after it moves)
        let write = () => {
            if (this.kind !== 'localsend' || !this.box) return;
            let [x, y] = this.box.get_transformed_position();
            let [w, h] = this.box.get_transformed_size();
            if (w > 1 && h > 1) this.writeRect([Math.round(x), Math.round(y), Math.round(w), Math.round(h)]);
        };
        this.sigs.push([this.actor, this.actor.connect('notify::allocation', write)]);
        this.sigs.push([box, box.connect('notify::allocation', write)]);
        // and a cheap re-check (nothing is written unless the rect changed): covers moves without a relayout
        this.timers.push(GLib.timeout_add(GLib.PRIORITY_LOW, 3000, () => { write(); return GLib.SOURCE_CONTINUE; }));
    }

    // rects of every LocalSend card, keyed by desklet id; null removes this one
    writeRect(rect) {
        let sig = rect ? rect.join(',') : '';
        if (sig === this._lsRect) return;
        this._lsRect = sig;
        let all = {};
        try { all = JSON.parse(readText(LS_RECTS) || '{}'); } catch (e) {}
        let key = String(this.instance_id);
        if (rect === null || this.kind !== 'localsend') delete all[key];
        else all[key] = {x: rect[0], y: rect[1], w: rect[2], h: rect[3], radius: 22};
        try {
            GLib.mkdir_with_parents(GLib.path_get_dirname(LS_RECTS), 0o755);
            GLib.file_set_contents(LS_RECTS, JSON.stringify(all));
        } catch (e) {}
    }

    // ---- clock ----
    buildClock(box) {
        this.date = this.label('', 'lg-widget-date', box);
        this.time = this.label('', 'lg-widget-time', box);
        this.wall = new CinnamonDesktop.WallClock();
        let update = () => {
            let now = GLib.DateTime.new_now_local();
            let fmt = this.wall.get_default_time_format().replace('%l', '%-l').replace(':%S', '');
            this.time.text = now.format(fmt).trim();
            this.date.text = now.format('%A, %-d %B').toUpperCase();
        };
        this.sigs.push([this.wall, this.wall.connect('notify::clock', update)]);
        update();
    }

    // ---- calendar ----
    buildCalendar(box) {
        let head = new St.BoxLayout({style_class: 'lg-widget-head'});
        this.month = this.label('', 'lg-widget-month', head);
        this.month.x_expand = true;
        this.month.clutter_text.ellipsize = 0;   // never "NOVEMB..."
        this.year = this.label('', 'lg-widget-sub', head);
        box.add_child(head);
        this.grid = new St.BoxLayout({vertical: true, style_class: 'lg-widget-grid'});
        box.add_child(this.grid);
        this.calDay = -1;
        this.wall = new CinnamonDesktop.WallClock();
        let update = () => this.drawCalendar();
        this.sigs.push([this.wall, this.wall.connect('notify::clock', update)]);
        update();
    }

    drawCalendar() {
        let now = GLib.DateTime.new_now_local();
        if (now.get_day_of_month() === this.calDay) return;
        this.calDay = now.get_day_of_month();
        this.month.text = now.format('%B').toUpperCase();
        this.year.text = now.format('%Y');
        this.grid.destroy_all_children();
        let row = new St.BoxLayout();
        for (let i = 0; i < 7; i++) {   // weekday initials, Sunday first
            let d = GLib.DateTime.new_local(2023, 1, 1 + i, 0, 0, 0);
            this.label(d.format('%a').substring(0, 1), 'lg-widget-cell lg-widget-wd', row);
        }
        this.grid.add_child(row);
        let first = GLib.DateTime.new_local(now.get_year(), now.get_month(), 1, 0, 0, 0);
        let lead = first.get_day_of_week() % 7;       // 1 = Monday ... 7 = Sunday -> 0 = Sunday
        let start = first.add_days(-lead);
        let daysInMonth = first.add_months(1).add_days(-1).get_day_of_month();
        let weeks = Math.ceil((lead + daysInMonth) / 7);
        for (let w = 0; w < weeks; w++) {
            row = new St.BoxLayout();
            for (let i = 0; i < 7; i++) {
                let c = start.add_days(w * 7 + i);
                let cls = 'lg-widget-cell';
                if (c.get_month() !== now.get_month()) cls += ' lg-widget-dim';
                else if (c.get_day_of_month() === now.get_day_of_month()) cls += ' lg-widget-today';
                this.label(String(c.get_day_of_month()), cls, row);
            }
            this.grid.add_child(row);
        }
    }

    // ---- system ----
    bar(parent, name) {
        let line = new St.BoxLayout({vertical: true, style_class: 'lg-widget-line'});
        let top = new St.BoxLayout();
        this.label(name, 'lg-widget-sub', top);
        top.add_child(new St.Widget({x_expand: true}));
        let value = this.label('–', 'lg-widget-value', top);
        line.add_child(top);
        let track = new St.BoxLayout({style_class: 'lg-widget-track', x_expand: true});   // fill grows from the left
        let fill = new St.Widget({style_class: 'lg-widget-fill lg-widget-fill-' + name.toLowerCase().replace(/[^a-z]/g, ''),
                                  x_align: Clutter.ActorAlign.START, x_expand: false});
        track.add_child(fill);
        line.add_child(track);
        parent.add_child(line);
        return {value, fill, track};
    }

    setBar(b, fraction, text) {
        b.value.text = text;
        let w = b.track.width || 230;
        b.fill.width = Math.max(4, Math.round(w * Math.max(0, Math.min(1, fraction))));
    }

    buildSystem(box) {
        this.label('SYSTEM', 'lg-widget-title', box);
        this.bCpu = this.bar(box, 'CPU');
        this.bRam = this.bar(box, 'RAM');
        this.bGpu = this.bar(box, 'GPU °C');
        this.bTemp = this.bar(box, 'CPU °C');
        this.bDisk = this.bar(box, 'DISK');
        this.diskTick = 0;
        this.gpuMon = findHwmon('amdgpu');
        this.cpuMon = findHwmon('k10temp');
        this.cpuPrev = null;
        this.every(3000, () => this.updateSystem());
    }

    updateSystem() {
        let stat = readText('/proc/stat');
        if (stat) {
            let v = stat.split('\n')[0].trim().split(/\s+/).slice(1).map(Number);
            let idle = v[3] + v[4], total = v.reduce((a, b) => a + b, 0);
            if (this.cpuPrev && total > this.cpuPrev[1]) {
                let use = 1 - (idle - this.cpuPrev[0]) / (total - this.cpuPrev[1]);
                this.setBar(this.bCpu, use, Math.round(use * 100) + '%');
            }
            this.cpuPrev = [idle, total];
        }
        let mem = readText('/proc/meminfo');
        if (mem) {
            let get = k => Number((mem.match(new RegExp('^' + k + ':\\s+(\\d+)', 'm')) || [0, 0])[1]);
            let total = get('MemTotal'), avail = get('MemAvailable');
            if (total) this.setBar(this.bRam, (total - avail) / total, ((total - avail) / 1048576).toFixed(1) + ' / ' + Math.round(total / 1048576) + ' GB');
        }
        let temp = (mon, b) => {
            let t = mon ? readText(mon + '/temp1_input') : null;
            if (t !== null) { let c = Number(t) / 1000; this.setBar(b, c / 100, Math.round(c) + '°'); }
        };
        temp(this.gpuMon, this.bGpu);
        temp(this.cpuMon, this.bTemp);
        if (this.diskTick++ % 20 === 0) {   // disk space changes slowly: once a minute
            try {
                let info = Gio.File.new_for_path('/').query_filesystem_info('filesystem::size,filesystem::free', null);
                let size = info.get_attribute_uint64('filesystem::size'), free = info.get_attribute_uint64('filesystem::free');
                if (size) this.setBar(this.bDisk, (size - free) / size, Math.round(free / 1e9) + ' GB free');
            } catch (e) {}
        }
    }

    // ---- now playing ----
    buildMusic(box) {
        let row = new St.BoxLayout({style_class: 'lg-widget-musicrow'});
        this.art = new St.Bin({style_class: 'lg-widget-art',
                               child: new St.Icon({icon_name: 'audio-x-generic-symbolic', icon_size: 26, style: 'icon-size: 26px;'})});
        row.add_child(this.art);
        let meta = new St.BoxLayout({vertical: true, x_expand: true, y_align: Clutter.ActorAlign.CENTER});
        this.label('NOW PLAYING', 'lg-widget-title', meta);
        this.title = this.label('Nothing playing', 'lg-widget-songtitle', meta);
        this.artist = this.label('', 'lg-widget-sub', meta);
        this.title.clutter_text.ellipsize = 3;   // Pango.EllipsizeMode.END
        this.artist.clutter_text.ellipsize = 3;
        row.add_child(meta);
        box.add_child(row);
        let ctl = new St.BoxLayout({style_class: 'lg-widget-controls', x_align: Clutter.ActorAlign.CENTER});
        let mk = (icon, method) => {
            let b = new St.Button({style_class: 'lg-widget-btn',
                                   child: new St.Icon({icon_name: icon, icon_size: 20, style: 'icon-size: 20px;'})});
            b.connect('clicked', () => this.player && this.callPlayer(method));
            ctl.add_child(b);
            return b;
        };
        mk('media-skip-backward-symbolic', 'Previous');
        this.playBtn = mk('media-playback-start-symbolic', 'PlayPause');
        mk('media-skip-forward-symbolic', 'Next');
        box.add_child(ctl);
        this.player = null;
        this.every(3000, () => this.updateMusic());
    }

    dbus(dest, path, iface, method, params, cb) {
        Gio.DBus.session.call(dest, path, iface, method, params, null, Gio.DBusCallFlags.NONE, 800, null, (conn, res) => {
            try { cb(conn.call_finish(res).deep_unpack()); } catch (e) { cb(null); }
        });
    }

    callPlayer(method) {
        this.dbus(this.player, '/org/mpris/MediaPlayer2', 'org.mpris.MediaPlayer2.Player', method, null, () => {
            GLib.timeout_add(GLib.PRIORITY_LOW, 300, () => { this.updateMusic(); return GLib.SOURCE_REMOVE; });
        });
    }

    updateMusic() {
        this.dbus('org.freedesktop.DBus', '/org/freedesktop/DBus', 'org.freedesktop.DBus', 'ListNames', null, r => {
            let names = r ? r[0].filter(n => n.startsWith('org.mpris.MediaPlayer2.')) : [];
            if (!names.length) { this.showTrack(null); return; }
            let results = [], left = names.length;
            for (let n of names) {
                this.dbus(n, '/org/mpris/MediaPlayer2', 'org.freedesktop.DBus.Properties', 'GetAll',
                          new GLib.Variant('(s)', ['org.mpris.MediaPlayer2.Player']), props => {
                    if (props) results.push([n, props[0]]);
                    if (--left === 0) this.pickTrack(results);
                });
            }
        });
    }

    pickTrack(results) {
        let unpack = v => (v && v.deep_unpack) ? v.deep_unpack() : v;
        let best = null;
        for (let [name, p] of results) {
            let status = unpack(p.PlaybackStatus);
            if (status === 'Stopped' || !p.Metadata) continue;
            let md = unpack(p.Metadata);
            let item = {name, status,
                        title: unpack(md['xesam:title']) || '',
                        artist: (unpack(md['xesam:artist']) || []).map(unpack).join(', '),
                        art: unpack(md['mpris:artUrl']) || ''};
            if (!best || (status === 'Playing' && best.status !== 'Playing')) best = item;
        }
        this.showTrack(best);
    }

    showTrack(t) {
        this.player = t ? t.name : null;
        this.title.text = t && t.title ? t.title : 'Nothing playing';
        this.artist.text = t ? t.artist : '';
        this.playBtn.child.icon_name = t && t.status === 'Playing' ? 'media-playback-pause-symbolic' : 'media-playback-start-symbolic';
        if (t && t.art && t.art.startsWith('file://')) {
            this.art.style = 'background-image: url("' + t.art.replace(/"/g, '') + '"); background-size: cover;';
            this.art.child.visible = false;
        } else {
            this.art.style = null;
            this.art.child.visible = true;
        }
    }
}

function main(metadata, deskletId) {
    return new GlassWidgets(metadata, deskletId);
}
