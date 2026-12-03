// eyeGeometry.js — pure Cairo eye geometry for the Ministry of Truth "minitru" eye.
// NO Cinnamon imports: this file can be unit-tested standalone (cjs + imports.cairo).
//
// Simplified GJS port: distilling the original draft to fewer details but same
// elegant shape & movement. Fewer lid samples, fewer lashes, leaner ornament
// specs — still smooth, still animated, still clipped-by-lid, still happy keyframes.
//
// Design space: 120 x 76, centre (60,50), half width 45, lid bulge AMP 26.
// Layers (in order): filled body, clipped pupil (filled gray iris, thick gray ring, dark
// dot), optional stroked upper lid (happy crescent/arch), then ornaments that
// follow the sampled UPPER lid at every state: 3 spikes, 2 corner horns, 4 lashes.
//
// EYE_STYLE exports the reusable body style (colours, viewbox, lid maths, frame table,
// pupil + stroke numbers) so the menu-eye extension can draw the same body.

// ===================== design space =====================
const EYE_VW = 120;               // viewbox width
const EYE_VH = 76;                // viewbox height
const EYE_CX = 60;                // centre x
const EYE_CY = 50;                // centre y
const EYE_HW = 45;                // half width (pointed corners at x = 15 / 105)
const EYE_AMP = 26;               // maximum lid bulge
// Full ink bounds at the normal frame, including the corner horns and lashes: x ~10..110,
// y ~12..76. 106x70 keeps a small safety margin for the +-2 px gaze parallax. Used only for
// fitting the drawing into the desklet tile; the body itself stays centred on (EYE_CX, EYE_CY),
// so the eye reads level and the ornaments fill the top.
const EYE_INK_W = 106;            // measured full width + safety
const EYE_INK_H = 70;             // measured full height + safety
const EYE_FX = [0.0, 0.132, 0.306, 0.5, 0.694, 0.868, 1.0]; // control x fractions
const LID_OUTER_K = 0.66;         // outer control height fraction
const LID_APEX_K = 1.0;           // apex control height fraction
const LID_SEGMENTS = 2;           // two cubics per lid
const LID_SAMPLES = 50;           // reduced from 200: fewer samples, smooth via cubic bezier
const LID_SAMPLE_FLOOR = 1;       // Math.max(1, ...) guard in at_x
const NORMAL_UP_EPS = 0.0001;     // flip the normal when it points down
const TAU = Math.PI * 2;

// ===================== colours =====================
const COL_WHITE = [0.96, 0.96, 0.97];
const COL_PINK = [1.0, 0.43, 0.68];
const COL_PINKLIGHT = [1.0, 0.82, 0.90];
const COL_DARK = [0.05, 0.05, 0.07];

// ===================== pupil =====================
const PUPIL_IRIS_R = 13.5;        // gray iris radius = 13.5 * pupil
const PUPIL_RING_SCALE = 0.52;    // inner ring radius = r * 0.52
const PUPIL_DOT_SCALE = 0.24;     // dark dot radius = r * 0.24
const PUPIL_DRAW_MIN = 0.01;      // below this the pupil is skipped (draft)
const PUPIL_OPEN_MIN = 0.6;       // blink scale at open=0 (0.8 at open=0.5)
const PUPIL_OPEN_MAX = 1.0;       // blink scale at open=1 (draft blink0.5 target)
// Gray iris look (restores a filled iris; thicker gray ring, not transparent/black)
const PUPIL_GRAY = [0.62, 0.62, 0.66];        // filled iris disc
const PUPIL_GRAY_RING = [0.74, 0.74, 0.78];   // thicker visible ring
const PUPIL_RING_THICK = 0.20;                // ring stroke width = r * this (thick)
const PUPIL_RING_R_SCALE = 0.72;              // ring sits this far out from centre
const PUPIL_DOT_COLOR = [0.10, 0.10, 0.12];   // ~dark pupil dot

// ===================== lid stroke =====================
const STROKE_DRAW_MIN = 0.01;     // below this no lid stroke (draft)
const STROKE_HAPPY3 = 3.5;        // h3 crescent stroke width
const STROKE_HAPPY4 = 6.0;        // h4 closed arch stroke width
const CAIRO_LINE_CAP_ROUND = 1;   // cairo.LINE_CAP_ROUND
const CAIRO_LINE_JOIN_ROUND = 1;  // cairo.LINE_JOIN_ROUND

// ===================== ornaments (simplified) =====================
const ORN_SCALE = 1.0;            // orn_scale default
const ORN_SINK = 1.0;             // base sinks into the body (reduced from 1.2)
const ORN_TIP_NORMAL = 0.5;       // spike tip direction: normal share
const ORN_TIP_UP = 0.5;           // spike tip direction: straight-up share
const ORN_STROKE_SWITCH = 0.5;    // use stroke_col for ornaments above this width

// Simplified: 3 centre spikes (kept), 2 corner horns, 4 lashes — leaner, less sharp
const SPIKE_SPECS = [
    [0.5, 5, 12, 0],              // tall centre spike: slimmer, shorter
    [0.35, 3, 5, 0],              // small spike left: finer, more subtle
    [0.65, 3, 5, 0]               // small spike right: finer, more subtle
];

// Thicker, slightly curved lashes: the bend keeps them from looking like stiff rods and
// lets them read as motion while the lid blinks/tracks. bend > 0 curls the mid outward.
const LASH_SPECS = [              // [side, x fraction, length, width, bend]
    [-1, 0.30, 9.0, 2.80, 0.9],   // upper outer lash: long + bold + curved
    [-1, 0.50, 8.0, 2.50, 0.8],   // upper middle lash: long + bold + curved
    [+1, 0.55, 8.0, 2.50, 0.8],   // upper middle lash (right): long + bold + curved
    [+1, 0.75, 9.0, 2.80, 0.9]    // upper outer lash: long + bold + curved
];

const LASH_ROT_DEG = 32;          // slightly more lean so curved tips sweep outward
const LASH_STEPS = 8;             // smoother taper for the thicker, curved lashes
const LASH_WIDTH_SCALE = 2.0;     // draft passes wd * 2.0 into lash()
const LASH_TIP_KEEP = 0.38;       // keep 38% of base width at the tip (avoids needle-thin look)

const HORN_SIZE = 6;              // smaller, more refined horns
const HORN_BASE_INSET = 1.0;      // a = (x - side*1.0, y + 0.5)
const HORN_BASE_OUTSET = 2.5;    // narrower base for leaner horns
const HORN_BASE_Y = 0.5;
const HORN_TIP_X = 0.70;          // slightly more inward tip
const HORN_TIP_Y = 1.50;
const HORN_C1_X = 0.05;           // first cubic controls
const HORN_C1_Y = 0.6;
const HORN_C2_X = 0.35;
const HORN_C2_Y = 1.2;
const HORN_C3_X = 1.0;            // second cubic controls
const HORN_C3_Y = 0.75;
const HORN_END_X = 4.0;           // reduced from 4.5
const HORN_END_Y = 2.0;           // reduced from 2.5

// ===================== frame table constants =====================
const BLINK_HALF = 0.5;           // blink0.5: 0.5 * AMP lids
const FRAME_BLINK_PUPIL = 0.8;    // blink0.5 pupil scale
const FRAME_HAPPY_PUPIL = 1.12;   // h1/h2 pupil scale
const FRAME_H1_COLOR_T = 0.55;    // h1 colour lerp(WHITE, PINKLIGHT, 0.55)
const FRAME_H2_COLOR_T = 0.85;    // h2 colour lerp(WHITE, PINKLIGHT, 0.85)
const FRAME_H1_TINT = 0.55;
const FRAME_H2_TINT = 0.85;
const FRAME_H3_TINT = 1.0;
const FRAME_H4_TINT = 1.0;
const FRAME_H2_HU = 0.9;          // h2 upper lid = 0.9 * AMP
const FRAME_H2_HL = 0.42;         // h2 lower lid = 0.42 * AMP
const FRAME_H3_HU = 0.62;         // h3 upper lid = 0.62 * AMP
const FRAME_H3_HL = -0.28;        // h3 lower lid = -0.28 * AMP (tip up)
const FRAME_H4_HU = 0.58;         // h4 upper lid = 0.58 * AMP
const FRAME_H4_HL = -0.58;        // h4 lower lid = -0.58 * AMP
const HAPPY_SEQUENCE = ['normal', 'happy1', 'happy2', 'happy3', 'happy4'];
const HAPPY_STEPS = HAPPY_SEQUENCE.length - 1;  // 4 eased segments
const HAPPY_OPEN_FOLD = 0.90;     // desklet folds happy into st.open: 1 - 0.90*happy
const HAPPY_OPEN_MIN_DENOM = 0.05;
const HAPPY_PARAM_EPS = 0.001;    // recover openness only while happy

// ===================== tracking =====================
const TRACK_GAZE_LERP = 0.15;     // current gaze lerps toward target ~0.15 per 60fps frame
const TRACK_FRAME_MS = 16.667;    // 60fps reference frame for the time-based lerp
const TRACK_HMAX_FRAC = 0.40;     // pupil centre max offset, fraction of eye half-width
const TRACK_VMAX_FRAC = 0.25;     // pupil centre max offset, fraction of eye half-height
const TRACK_BODY_MIN = 1.0;       // whole-eye body parallax toward pointer (px)
const TRACK_BODY_MAX = 2.0;       // ... at full deflection
const TRACK_PUPIL_NARROW = 0.18;  // kept for API compatibility (draft pupil is round)
const TRACK_HAPPY_STRENGTH = 0.5; // tracking strength while happy
const TRACK_UNIT_MIN = 1e-6;

// ===================== small maths =====================
function lerp(a, b, t) { return a + (b - a) * t; }
function clamp01(x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
function easeInOut(x) { x = clamp01(x); return x * x * (3 - 2 * x); }
function smoothstep(x) { return easeInOut(x); }
function gazeAlpha(dt) { return 1 - Math.pow(1 - TRACK_GAZE_LERP, Math.max(1, dt || TRACK_FRAME_MS) / TRACK_FRAME_MS); }
function hexrgb(h) {
    h = (h || '#ffffff').replace('#', '');
    if (h.length === 3) h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2];
    return [parseInt(h.substr(0, 2), 16) / 255, parseInt(h.substr(2, 2), 16) / 255, parseInt(h.substr(4, 2), 16) / 255];
}
function mixRgb(a, b, t) { return [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)]; }

// ===================== lids =====================
function lidX(f) { return EYE_CX - EYE_HW + f * 2 * EYE_HW; }
function lidY(h, sign, k) { return EYE_CY + sign * k * h; }

// Two cubic segments per lid, corner -> apex -> corner. sign -1 upper, +1 lower.
// h may be negative to flip the lid's direction (happy arch).
function lidBeziers(h, sign) {
    let x0 = EYE_CX - EYE_HW;
    let out = [];
    out.push([
        [x0, EYE_CY],
        [lidX(EYE_FX[1]), lidY(h, sign, LID_OUTER_K)],
        [lidX(EYE_FX[2]), lidY(h, sign, LID_APEX_K)],
        [lidX(EYE_FX[3]), lidY(h, sign, LID_APEX_K)]
    ]);
    out.push([
        [lidX(EYE_FX[3]), lidY(h, sign, LID_APEX_K)],
        [lidX(EYE_FX[4]), lidY(h, sign, LID_APEX_K)],
        [lidX(EYE_FX[5]), lidY(h, sign, LID_OUTER_K)],
        [lidX(EYE_FX[6]), EYE_CY]
    ]);
    return out;
}

function bez(p0, p1, p2, p3, t) {
    let u = 1 - t;
    return [u * u * u * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t * t * t * p3[0],
            u * u * u * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t * t * t * p3[1]];
}

// Polyline sampled exactly like the draft: n/2 points per segment, then the right corner.
function lidSamples(h, sign, n) {
    n = n == null ? LID_SAMPLES : n;
    let half = Math.floor(n / 2);
    let segs = lidBeziers(h, sign);
    let pts = [];
    for (let s = 0; s < segs.length; s++) {
        for (let i = 0; i < half; i++) pts.push(bez(segs[s][0], segs[s][1], segs[s][2], segs[s][3], i / half));
    }
    pts.push([EYE_CX + EYE_HW, EYE_CY]);
    return pts;
}

// Point on the sampled lid at x, outward-up normal, and unit tangent (draft at_x).
function atX(pts, x) {
    let best = 0, bestD = Infinity;
    for (let i = 0; i < pts.length - 1; i++) {
        let d = Math.abs(pts[i][0] - x);
        if (d < bestD) { bestD = d; best = i; }
    }
    let i = Math.max(LID_SAMPLE_FLOOR, Math.min(best, pts.length - 2));
    let p = pts[i];
    let dx = pts[i + 1][0] - pts[i - 1][0];
    let dy = pts[i + 1][1] - pts[i - 1][1];
    let L = Math.sqrt(dx * dx + dy * dy) || 1;
    let nx = dy / L, ny = -dx / L;            // one of the normals
    if (ny > NORMAL_UP_EPS) { nx = -nx; ny = -ny; }  // want it pointing up (negative y)
    return [p, [nx, ny], [dx / L, dy / L]];
}

function rot(v, deg) {
    let a = deg * Math.PI / 180;
    return [v[0] * Math.cos(a) - v[1] * Math.sin(a), v[0] * Math.sin(a) + v[1] * Math.cos(a)];
}

// ===================== paths =====================
function emitLid(cr, segs, reverse) {
    let list = reverse ? [segs[1], segs[0]] : segs;
    for (let i = 0; i < list.length; i++) {
        let s = list[i];
        if (reverse) cr.curveTo(s[2][0], s[2][1], s[1][0], s[1][1], s[0][0], s[0][1]);
        else cr.curveTo(s[1][0], s[1][1], s[2][0], s[2][1], s[3][0], s[3][1]);
    }
}

// Body: upper left -> right, lower right -> left, pointed corners, closed.
function bodyPath(cr, hu, hl) {
    let ub = lidBeziers(hu, -1);
    let lb = lidBeziers(hl, +1);
    cr.newPath();
    cr.moveTo(ub[0][0][0], ub[0][0][1]);
    emitLid(cr, ub, false);
    emitLid(cr, lb, true);
    cr.closePath();
}

// One lid only (used for the happy crescent/arch stroke).
function lidPath(cr, h, sign) {
    let segs = lidBeziers(h, sign);
    cr.newPath();
    cr.moveTo(segs[0][0][0], segs[0][0][1]);
    emitLid(cr, segs, false);
}

// ===================== ornaments =====================
// Spike: triangle with base on the lid along tangent, tip along normal/up.
function tri(cr, base, nrm, tang, width, height, lean) {
    let a = [base[0] - tang[0] * width / 2, base[1] - tang[1] * width / 2];
    let b = [base[0] + tang[0] * width / 2, base[1] + tang[1] * width / 2];
    // sink the base slightly into the body so there is no gap
    a = [a[0] + nrm[0] * ORN_SINK, a[1] + nrm[1] * ORN_SINK];
    b = [b[0] + nrm[0] * ORN_SINK, b[1] + nrm[1] * ORN_SINK];
    let dx = nrm[0] * ORN_TIP_NORMAL, dy = nrm[1] * ORN_TIP_NORMAL - ORN_TIP_UP;
    let L = Math.sqrt(dx * dx + dy * dy) || 1;
    let tip = [base[0] + dx / L * height, base[1] + dy / L * height];
    cr.moveTo(a[0], a[1]); cr.lineTo(tip[0], tip[1]); cr.lineTo(b[0], b[1]); cr.closePath();
    cr.fill();
}

// Thin tapered curved lash lying toward the outer corner. side -1 left, +1 right.
function lash(cr, base, nrm, tang, side, length, width, bend) {
    let d = rot(nrm, LASH_ROT_DEG * side);
    let tip = [base[0] + d[0] * length, base[1] + d[1] * length];
    let mid = [base[0] + d[0] * length * 0.5 + nrm[0] * bend,
               base[1] + d[1] * length * 0.5 + nrm[1] * bend];
    let left = [], right = [];
    for (let i = 0; i <= LASH_STEPS; i++) {
        let t = i / LASH_STEPS;
        let u = 1 - t;
        let px = u * u * base[0] + 2 * u * t * mid[0] + t * t * tip[0];
        let py = u * u * base[1] + 2 * u * t * mid[1] + t * t * tip[1];
        let dx = 2 * u * (mid[0] - base[0]) + 2 * t * (tip[0] - mid[0]);
        let dy = 2 * u * (mid[1] - base[1]) + 2 * t * (tip[1] - mid[1]);
        let L = Math.sqrt(dx * dx + dy * dy) || 1;
        let ox = -dy / L, oy = dx / L;
        // taper toward LASH_TIP_KEEP (never to zero), so the lash stays visibly bold
        let w = width * (1 - (1 - LASH_TIP_KEEP) * t) * 0.5;
        left.push([px + ox * w, py + oy * w]);
        right.push([px - ox * w, py - oy * w]);
    }
    cr.moveTo(left[0][0], left[0][1]);
    for (let i = 1; i < left.length; i++) cr.lineTo(left[i][0], left[i][1]);
    for (let i = right.length - 1; i >= 0; i--) cr.lineTo(right[i][0], right[i][1]);
    cr.closePath(); cr.fill();
}

// One mirrored curved horn per corner.
function horn(cr, corner, side, upx, size) {
    let x = corner[0], y = corner[1];
    let a = [x - side * HORN_BASE_INSET, y + HORN_BASE_Y];
    let b = [x + side * HORN_BASE_OUTSET, y + HORN_BASE_Y];
    let tip = [x + side * size * HORN_TIP_X, y - size * HORN_TIP_Y];
    cr.moveTo(a[0], a[1]);
    cr.curveTo(x + side * size * HORN_C1_X, y - size * HORN_C1_Y,
               x + side * size * HORN_C2_X, y - size * HORN_C2_Y,
               tip[0], tip[1]);
    cr.curveTo(x + side * size * HORN_C3_X, y - size * HORN_C3_Y,
               x + side * HORN_END_X, y - HORN_END_Y,
               b[0], b[1]);
    cr.closePath(); cr.fill();
}

// All ornaments follow the upper lid samples.
function drawOrnaments(cr, up, color, strokeW, strokeCol, ornScale) {
    let s = ornScale == null ? ORN_SCALE : ornScale;
    let ink = (strokeW > ORN_STROKE_SWITCH && strokeCol) ? strokeCol : color;
    cr.setSourceRGB(ink[0], ink[1], ink[2]);
    for (let i = 0; i < SPIKE_SPECS.length; i++) {
        let spec = SPIKE_SPECS[i];
        let x = EYE_CX - EYE_HW + spec[0] * 2 * EYE_HW;
        let at = atX(up, x);
        tri(cr, at[0], at[1], at[2], spec[1] * s, spec[2] * s, spec[3]);
    }
    horn(cr, [EYE_CX - EYE_HW, EYE_CY], -1, 0, HORN_SIZE * s);
    horn(cr, [EYE_CX + EYE_HW, EYE_CY], +1, 0, HORN_SIZE * s);
    for (let i = 0; i < LASH_SPECS.length; i++) {
        let spec = LASH_SPECS[i];
        let x = EYE_CX - EYE_HW + spec[1] * 2 * EYE_HW;
        let at = atX(up, x);
        lash(cr, at[0], at[1], at[2], spec[0], spec[2] * s, spec[3] * LASH_WIDTH_SCALE * s, spec[4]);
    }
}

// ===================== pupil =====================
// Filled gray iris (transparent background rolled back) + thick gray ring + dark dot.
// The disc fills the whole iris so the widget/(happy) background no longer shows through.
function drawPupil(dr, hu, hl, tint, pupil, px, py) {
    if (!(pupil > PUPIL_DRAW_MIN)) return;
    let r = PUPIL_IRIS_R * pupil;
    let cx = EYE_CX + (px || 0), cy = EYE_CY + (py || 0);
    dr.save();
    bodyPath(dr, hu, hl);
    dr.clip();
    // 1) filled gray iris disc: restores an opaque background (no see-through centre)
    dr.setSourceRGB(PUPIL_GRAY[0], PUPIL_GRAY[1], PUPIL_GRAY[2]);
    dr.arc(cx, cy, r, 0, TAU); dr.fill();
    // 2) thick light-gray ring for definition (stroke: thicker than a hairline)
    dr.setSourceRGB(PUPIL_GRAY_RING[0], PUPIL_GRAY_RING[1], PUPIL_GRAY_RING[2]);
    dr.setLineWidth(r * PUPIL_RING_THICK);
    dr.arc(cx, cy, r * PUPIL_RING_R_SCALE, 0, TAU); dr.stroke();
    // 3) dark pupil dot on top
    dr.setSourceRGB(PUPIL_DOT_COLOR[0], PUPIL_DOT_COLOR[1], PUPIL_DOT_COLOR[2]);
    dr.arc(cx, cy, r * PUPIL_DOT_SCALE, 0, TAU); dr.fill();
    dr.restore();
}

// ===================== frame table =====================
// Exactly the draft's frames(): values are not redesigned.
function frames() {
    let F = {};
    F['normal'] = { hu: EYE_AMP, hl: EYE_AMP, color: COL_WHITE.slice(), pupil: 1.0 };
    F['blink0.5'] = { hu: EYE_AMP * BLINK_HALF, hl: EYE_AMP * BLINK_HALF,
                      color: COL_WHITE.slice(), pupil: FRAME_BLINK_PUPIL };
    F['happy1'] = { hu: EYE_AMP, hl: EYE_AMP,
                    color: mixRgb(COL_WHITE, COL_PINKLIGHT, FRAME_H1_COLOR_T),
                    pupil: FRAME_HAPPY_PUPIL, tint: FRAME_H1_TINT };
    F['happy2'] = { hu: EYE_AMP * FRAME_H2_HU, hl: EYE_AMP * FRAME_H2_HL,
                    color: mixRgb(COL_WHITE, COL_PINKLIGHT, FRAME_H2_COLOR_T),
                    pupil: FRAME_HAPPY_PUPIL, tint: FRAME_H2_TINT };
    F['happy3'] = { hu: EYE_AMP * FRAME_H3_HU, hl: EYE_AMP * FRAME_H3_HL,
                    color: COL_PINKLIGHT.slice(), pupil: 0.0, tint: FRAME_H3_TINT,
                    stroke_w: STROKE_HAPPY3, stroke_col: COL_PINK.slice() };
    F['happy4'] = { hu: EYE_AMP * FRAME_H4_HU, hl: EYE_AMP * FRAME_H4_HL,
                    color: COL_PINK.slice(), pupil: 0.0, tint: FRAME_H4_TINT,
                    stroke_w: STROKE_HAPPY4, stroke_col: COL_PINK.slice() };
    return F;
}

// Missing frame keys take the draft's draw_eye defaults.
function frameParams(f) {
    return {
        hu: f.hu, hl: f.hl,
        color: f.color || COL_WHITE,
        pupil: f.pupil == null ? 1.0 : f.pupil,
        tint: f.tint || 0.0,
        stroke_w: f.stroke_w || 0.0,
        stroke_col: f.stroke_col || f.color || COL_WHITE
    };
}

const HAPPY_KEYS = HAPPY_SEQUENCE.map(function (name) { return frameParams(frames()[name]); });

// happy 0..1 -> every frame parameter, eased across the four designed steps.
// C0 continuous and zero velocity at each designed key (ease-in-out), so no jumps at
// h1/h2/h3/h4.
function happyParams(happy) {
    let h = clamp01(happy);
    let pos = h * HAPPY_STEPS;
    let i = Math.min(HAPPY_STEPS - 1, Math.floor(pos));
    let k = easeInOut(pos - i);
    let a = HAPPY_KEYS[i], b = HAPPY_KEYS[i + 1];
    return {
        hu: lerp(a.hu, b.hu, k),
        hl: lerp(a.hl, b.hl, k),
        color: mixRgb(a.color, b.color, k),
        pupil: lerp(a.pupil, b.pupil, k),
        tint: lerp(a.tint, b.tint, k),
        stroke_w: lerp(a.stroke_w, b.stroke_w, k),
        stroke_col: mixRgb(a.stroke_col, b.stroke_col, k)
    };
}

// ===================== gaze math =====================
// Normalized target -> clamped pupil offset + body parallax (kept from the working code,
// re-based on the 120x76 body).
function computeTracking(upper, lower, gazeX, gazeY, happy) {
    happy = clamp01(happy || 0);
    let strength = happy > HAPPY_PARAM_EPS ? TRACK_HAPPY_STRENGTH : 1.0;
    let gx = gazeX == null ? 0 : gazeX, gy = gazeY == null ? 0 : gazeY;
    gx = (gx < -1 ? -1 : gx > 1 ? 1 : gx) * strength;
    gy = (gy < -1 ? -1 : gy > 1 ? 1 : gy) * strength;
    let minX = upper[0][0], maxX = upper[upper.length - 1][0];
    let halfW = (maxX - minX) / 2.0;
    let topMin = upper[0][1], botMax = lower[0][1];
    for (let i = 1; i < upper.length; i++) {
        if (upper[i][1] < topMin) topMin = upper[i][1];
        if (lower[i][1] > botMax) botMax = lower[i][1];
    }
    let halfH = (botMax - topMin) / 2.0;
    let hmax = TRACK_HMAX_FRAC * halfW, vmax = TRACK_VMAX_FRAC * halfH;
    let dx = gx * hmax, dy = gy * vmax;
    let e = (hmax > 0 ? dx * dx / (hmax * hmax) : 0) + (vmax > 0 ? dy * dy / (vmax * vmax) : 0);
    if (e > 1) { let s = 1 / Math.sqrt(e); dx *= s; dy *= s; }
    let m = Math.sqrt(gx * gx + gy * gy);
    let ux = m > TRACK_UNIT_MIN ? gx / m : 0, uy = m > TRACK_UNIT_MIN ? gy / m : 0;
    let k = Math.min(1, m);
    let bodyMag = (TRACK_BODY_MIN + (TRACK_BODY_MAX - TRACK_BODY_MIN) * k) * k;
    let bodyX = ux * bodyMag, bodyY = uy * bodyMag;
    let edge = hmax > 0 ? Math.min(1, Math.abs(dx) / hmax) : 0;
    let pupilScaleX = 1 - TRACK_PUPIL_NARROW * edge;
    return { dx: dx, dy: dy, bodyX: bodyX, bodyY: bodyY, pupilScaleX: pupilScaleX,
             hmax: hmax, vmax: vmax, gazeX: gx, gazeY: gy };
}

// ===================== drawing =====================
// Direct port of draw_eye() without the caller transform. Draws one frame at design size.
function drawEyeCore(cr, hu, hl, color, strokeW, strokeCol, pupil, px, py, tint, ornScale) {
    let up = lidSamples(hu, -1);

    // body: filled, pointed corners
    bodyPath(cr, hu, hl);
    cr.setSourceRGB(color[0], color[1], color[2]);
    cr.fill();

    // pupil, clipped by the body
    drawPupil(cr, hu, hl, tint, pupil, px, py);

    // stroked upper lid (happy crescent/arch)
    if (strokeW > STROKE_DRAW_MIN) {
        let sc = strokeCol || color;
        cr.setSourceRGB(sc[0], sc[1], sc[2]);
        cr.setLineWidth(strokeW);
        cr.setLineCap(CAIRO_LINE_CAP_ROUND);
        cr.setLineJoin(CAIRO_LINE_JOIN_ROUND);
        lidPath(cr, hu, -1);
        cr.stroke();
    }

    // ornaments follow the upper lid at every state
    drawOrnaments(cr, up, color, strokeW, strokeCol, ornScale);
}

// Draw the minitru eye at (ox,oy), design units scaled by (sx,sy).
// opts.happy 0..1, opts.open 0..1 (desklet st.open), opts.gazeX/gazeY -1..1.
function drawMinitruEye(cr, frameTable, opts) {
    opts = opts || {};
    let sx = opts.scaleX == null ? 1 : opts.scaleX;
    let sy = opts.scaleY == null ? 1 : opts.scaleY;
    let ox = opts.ox || 0, oy = opts.oy || 0;
    let happy = clamp01(opts.happy || 0);
    let openRaw = clamp01(opts.open == null ? 1 : opts.open);

    // desklet.js folds the happy squint into st.open; recover the blink/hover/glare
    // openness so the designed happy hu/hl values survive.
    let o = openRaw;
    if (happy > HAPPY_PARAM_EPS) {
        o = clamp01(openRaw / Math.max(HAPPY_OPEN_MIN_DENOM, 1 - HAPPY_OPEN_FOLD * happy));
    }

    let P = happyParams(happy);
    let hu = P.hu * o, hl = P.hl * o;
    // blink0.5: pupil 0.8 at open 0.5, 1.0 at open 1
    let pupilOpen = lerp(PUPIL_OPEN_MIN, PUPIL_OPEN_MAX, o);
    let pupil = opts.drawPupil === false ? 0 : P.pupil * pupilOpen;

    let up = lidSamples(hu, -1);
    let lo = lidSamples(hl, +1);
    let tr = computeTracking(up, lo, opts.gazeX, opts.gazeY, happy);

    cr.save();
    // body parallax is expressed in output pixels, as before
    cr.translate(ox + tr.bodyX, oy + tr.bodyY);
    cr.scale(sx, sy);
    drawEyeCore(cr, hu, hl, P.color, P.stroke_w, P.stroke_col, pupil, tr.dx, tr.dy, P.tint, opts.ornScale);
    cr.restore();
}

// ===================== compatibility helpers =====================
// Kept for callers that still blend stored keyframe objects.
function blendFrames(a, b, k) {
    k = clamp01(k);
    function iv(arr1, arr2) { return arr1.map(function (v, i) { return lerp(v, arr2[i], k); }); }
    let fr = { name: a.name, xs: a.xs.slice(), sharp: (k >= 0.5 ? (b.sharp || []) : (a.sharp || [])).slice(),
               stroke: lerp(a.stroke || 2.5, b.stroke || 2.5, k),
               fill: k >= 1 ? b.fill : a.fill, strokeColor: k >= 0.5 ? (b.strokeColor || a.strokeColor) : (a.strokeColor || b.strokeColor),
               params: b.params || a.params || null };
    fr.upper = iv(a.upper, b.upper); fr.lower = iv(a.lower, b.lower);
    if (a.pupil && b.pupil) fr.pupil = { x: lerp(a.pupil.x, b.pupil.x, k), y: lerp(a.pupil.y, b.pupil.y, k), r: lerp(a.pupil.r, b.pupil.r, k) };
    else fr.pupil = k < 0.5 ? a.pupil : b.pupil;
    return fr;
}

function minitruHappyFrame(framesArg, happy) {
    let h = clamp01(happy);
    let seq = framesArg;
    let segs = seq.length - 1; let pos = h * segs; let i = Math.min(segs - 1, Math.floor(pos)); let k = easeInOut(pos - i);
    if (h >= 1) return seq[seq.length - 1];
    if (h <= 0) return seq[0];
    return blendFrames(seq[i], seq[i + 1], k);
}

// ===================== exports =====================
// Reusable body style: the menu-eye extension can draw the same body/ornaments.
const STYLE_TABLE = {
    VW: EYE_VW, VH: EYE_VH, CX: EYE_CX, CY: EYE_CY, HW: EYE_HW, AMP: EYE_AMP, FX: EYE_FX,
    INK_W: EYE_INK_W, INK_H: EYE_INK_H,
    LID_OUTER_K: LID_OUTER_K, LID_APEX_K: LID_APEX_K, LID_SAMPLES: LID_SAMPLES,
    WHITE: COL_WHITE, PINK: COL_PINK, PINKLIGHT: COL_PINKLIGHT, DARK: COL_DARK,
    PUPIL_IRIS_R: PUPIL_IRIS_R, PUPIL_RING_SCALE: PUPIL_RING_SCALE, PUPIL_DOT_SCALE: PUPIL_DOT_SCALE,
    STROKE_HAPPY3: STROKE_HAPPY3, STROKE_HAPPY4: STROKE_HAPPY4,
    SPIKE_SPECS: SPIKE_SPECS, LASH_SPECS: LASH_SPECS, HORN_SIZE: HORN_SIZE,
    frames: frames
};

var EYE_GEOM = {
    // maths
    lerp: lerp, clamp01: clamp01, easeInOut: easeInOut, smoothstep: smoothstep,
    gazeAlpha: gazeAlpha, hexrgb: hexrgb, mixRgb: mixRgb, rot: rot,
    // lids / paths
    lidBeziers: lidBeziers, lidSamples: lidSamples, atX: atX, bez: bez,
    bodyPath: bodyPath, lidPath: lidPath,
    // ornaments / layers
    tri: tri, lash: lash, horn: horn, drawOrnaments: drawOrnaments,
    drawPupil: drawPupil, drawEyeCore: drawEyeCore,
    // frames / animation
    frames: frames, frameParams: frameParams, happyParams: happyParams,
    blendFrames: blendFrames, minitruHappyFrame: minitruHappyFrame,
    // tracking
    computeTracking: computeTracking,
    // main
    drawMinitruEye: drawMinitruEye,
    // constants
    EYE_STYLE: STYLE_TABLE,
    EYE_VW: EYE_VW, EYE_VH: EYE_VH, EYE_CX: EYE_CX, EYE_CY: EYE_CY,
    EYE_HW: EYE_HW, EYE_AMP: EYE_AMP, EYE_FX: EYE_FX,
    WHITE: COL_WHITE, PINK: COL_PINK, PINKLIGHT: COL_PINKLIGHT, DARK: COL_DARK,
    TRACK_GAZE_LERP: TRACK_GAZE_LERP, TRACK_HMAX_FRAC: TRACK_HMAX_FRAC,
    TRACK_VMAX_FRAC: TRACK_VMAX_FRAC, TRACK_BODY_MIN: TRACK_BODY_MIN,
    TRACK_BODY_MAX: TRACK_BODY_MAX, TRACK_HAPPY_STRENGTH: TRACK_HAPPY_STRENGTH,
    HAPPY_SEQUENCE: HAPPY_SEQUENCE, HAPPY_STEPS: HAPPY_STEPS
};

// dual export: Cinnamon GJS `imports` and Node/cjs `require`
if (typeof module !== 'undefined' && module.exports) module.exports = EYE_GEOM;
var EYE_STYLE = STYLE_TABLE;
var __eg = EYE_GEOM;