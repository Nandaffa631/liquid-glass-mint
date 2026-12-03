// eyeGeometry.js — pure Cairo eye geometry for the Ministry of Truth "minitru" eye.
// NO Cinnamon imports: this file can be unit-tested standalone (cjs + imports.gi.cairo).
//
// LOOK (normal body) is copied from the menu eye in extensions/big-brother-eye@liquid-glass/
// extension.js: the same 16-unit `almond` outline, filled with no outline, the same CLEAR iris
// ring (3.1) + round pupil dot (1.5), drawn at size/16. The happy keyframes still drive the
// 5-stage squint and the closed arch, but their 120x50 lid offsets are remapped onto the
// 16-unit almond so the resting eye has the menu eye's height instead of a flat letterboxed lens.
// Brows are a separate shape above the upper lid (small gap): 3 spikes, 7 tapered lashes and a
// small curved horn at each corner, filled with the body ink, no outline.
// Tracking constants and math stay in this file; animation state/timing stays in desklet.js.

// ---- tracking (all tunables for the gaze live here) ----
const TRACK_GAZE_LERP = 0.15;     // current gaze lerps toward target ~0.15 per 60fps frame
const TRACK_FRAME_MS = 16.667;    // 60fps reference frame for the time-based lerp
const TRACK_HMAX_FRAC = 0.40;     // pupil centre max offset, fraction of eye half-width
const TRACK_VMAX_FRAC = 0.25;     // pupil centre max offset, fraction of eye half-height
const TRACK_BODY_MIN = 1.0;       // whole-eye body parallax toward pointer (px)
const TRACK_BODY_MAX = 2.0;       // ... at full deflection
const TRACK_PUPIL_NARROW = 0.18;  // pupil narrows up to this fraction at the far edge
const TRACK_HAPPY_STRENGTH = 0.5; // tracking strength while happy

// ---- menu-eye body (16-unit design space, same numbers as extension.js) ----
const EYE_SPACE = 16;             // widget size is divided by 16
const BODY_HALF_W = 7.2;          // almond spans x 0.8..15.2
const PUPIL_RING_R = 3.1;         // CLEAR iris ring radius
const PUPIL_R = 1.5;              // resting pupil dot radius
const PUPIL_HAPPY_R = 2.3;        // happy1/happy2 pupil dot radius
const ARCH_LINE_W = 1.5;          // closed happy arch line width (round caps)

// ---- brows (16-unit design space) ----
const BROW_GAP = 0.55;            // gap between upper lid and brow base
const BROW_LASH_COUNT = 7;
const BROW_LASH_LEN = 1.5;
const BROW_LASH_BASE = 0.13;
const BROW_SPIKE_MID_H = 2.4;     // tall centre spike
const BROW_SPIKE_SIDE_H = 1.3;    // two small side spikes
const BROW_SPIKE_MID_HALF = 0.65;
const BROW_SPIKE_SIDE_HALF = 0.42;
// horn outline relative to the upper outer corner (from the approved 120x50 frames, remapped)
const BROW_HORN = [[-0.24, 0.17], [-0.40, -1.00], [-0.56, -2.67], [-0.08, -2.67]];

function lerp(a, b, t) { return a + (b - a) * t; }
function clamp01(x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
function easeInOut(x) { x = clamp01(x); return x * x * (3 - 2 * x); }
// time-based equivalent of "lerp 0.15 per 60fps frame", so tracking feels the same at 25 or 60 fps
function gazeAlpha(dt) { return 1 - Math.pow(1 - TRACK_GAZE_LERP, Math.max(1, dt || TRACK_FRAME_MS) / TRACK_FRAME_MS); }
function hexrgb(h) {
    h = (h || '#ffffff').replace('#', '');
    if (h.length === 3) h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2];
    return [parseInt(h.substr(0, 2), 16) / 255, parseInt(h.substr(2, 2), 16) / 255, parseInt(h.substr(4, 2), 16) / 255];
}

// ---- menu eye almond, unchanged (16-unit space) ----
function almond(cr, o) {
    let h = 5 * o;
    cr.moveTo(0.8, 8);
    cr.curveTo(2.7, 8 - 0.66 * h, 5.2, 8 - h, 8, 8 - h);
    cr.curveTo(10.8, 8 - h, 13.3, 8 - 0.66 * h, 15.2, 8);
    cr.curveTo(13.3, 8 + 0.66 * h, 10.8, 8 + h, 8, 8 + h);
    cr.curveTo(5.2, 8 + h, 2.7, 8 + 0.66 * h, 0.8, 8);
    cr.closePath();
}

// 13 control points of the menu almond: upper 0..6, lower 7..12 (reverse order back to 0.8,8).
function almondPoints(o) {
    let h = 5 * clamp01(o);
    return [
        [0.8, 8],
        [2.7, 8 - 0.66 * h], [5.2, 8 - h], [8, 8 - h],
        [10.8, 8 - h], [13.3, 8 - 0.66 * h], [15.2, 8],
        [13.3, 8 + 0.66 * h], [10.8, 8 + h], [8, 8 + h],
        [5.2, 8 + h], [2.7, 8 + 0.66 * h], [0.8, 8]
    ];
}

function bodyPath(cr, p) {
    cr.newPath();
    cr.moveTo(p[0][0], p[0][1]);
    cr.curveTo(p[1][0], p[1][1], p[2][0], p[2][1], p[3][0], p[3][1]);
    cr.curveTo(p[4][0], p[4][1], p[5][0], p[5][1], p[6][0], p[6][1]);
    cr.curveTo(p[7][0], p[7][1], p[8][0], p[8][1], p[9][0], p[9][1]);
    cr.curveTo(p[10][0], p[10][1], p[11][0], p[11][1], p[12][0], p[12][1]);
    cr.closePath();
}

// upper/lower as two cubic segments, for sampling the lid and rooting the brow on it
function upperSegs(p) { return [[p[0], p[1], p[2], p[3]], [p[3], p[4], p[5], p[6]]]; }
function lowerSegs(p) { return [[p[6], p[7], p[8], p[9]], [p[9], p[10], p[11], p[12]]]; }

// ---- Catmull-Rom -> cubic bezier (only used for the closed happy arch and sampling) ----
function bezierSegments(pts, sharp) {
    sharp = sharp || [];
    let n = pts.length, segs = [];
    let P = [pts[0]].concat(pts, [pts[n - 1]]);
    for (let i = 0; i < n - 1; i++) {
        let p0 = P[i], p1 = P[i + 1], p2 = P[i + 2], p3 = P[i + 3];
        let c1 = [p1[0], p1[1]], c2 = [p2[0], p2[1]];
        if (sharp.indexOf(i) < 0) { c1 = [p1[0] + (p2[0] - p0[0]) / 6.0, p1[1] + (p2[1] - p0[1]) / 6.0]; }
        if (sharp.indexOf(i + 1) < 0) { c2 = [p2[0] - (p3[0] - p1[0]) / 6.0, p2[1] - (p3[1] - p1[1]) / 6.0]; }
        segs.push([p1.slice(), c1, c2, p2.slice()]);
    }
    return segs;
}

function emitCurve(cr, pts, sx, sy, ox, oy, sharp, move) {
    if (move) cr.moveTo(ox + pts[0][0] * sx, oy + pts[0][1] * sy);
    let segs = bezierSegments(pts, sharp);
    for (let k = 0; k < segs.length; k++) {
        let c1 = segs[k][1], c2 = segs[k][2], b = segs[k][3];
        cr.curveTo(ox + c1[0] * sx, oy + c1[1] * sy, ox + c2[0] * sx, oy + c2[1] * sy, ox + b[0] * sx, oy + b[1] * sy);
    }
}

function sampleSeg(segs, t) {
    let n = segs.length, k = Math.min(n - 1, Math.floor(t * n)), u = t * n - k, seg = segs[k];
    let a = seg[0], c1 = seg[1], c2 = seg[2], b = seg[3], mt = 1 - u;
    return [mt * mt * mt * a[0] + 3 * mt * mt * u * c1[0] + 3 * mt * u * u * c2[0] + u * u * u * b[0],
            mt * mt * mt * a[1] + 3 * mt * mt * u * c1[1] + 3 * mt * u * u * c2[1] + u * u * u * b[1]];
}

// ---- happy frame (120x50) offsets remapped onto the 16-unit almond ----
// x: keyframe 15..105 -> almond 0.8..15.2;  y: keyframe 25 +/- -> almond 8 +/- (dy/3)
function kfX(x) { return 8 + (x - 60) * (14.4 / 90); }
function kfY(y) { return 8 + (y - 25) / 3; }
const KF_XS = [0.8, 4.4, 8, 11.6, 15.2];

function kfDeltas(normal, frame, key) {
    let out = [];
    for (let i = 0; i < normal[key].length; i++) out.push((frame[key][i] - normal[key][i]) / 3);
    return out;
}
function deltaAt(ds, x) {
    if (x <= KF_XS[0]) return ds[0];
    if (x >= KF_XS[KF_XS.length - 1]) return ds[ds.length - 1];
    for (let i = 0; i < KF_XS.length - 1; i++) {
        if (x <= KF_XS[i + 1]) {
            let t = (x - KF_XS[i]) / (KF_XS[i + 1] - KF_XS[i]);
            return lerp(ds[i], ds[i + 1], t);
        }
    }
    return 0;
}

function bodyPoints(open, normal, frame) {
    let p = almondPoints(open);
    if (!normal || !frame) return p;
    let du = kfDeltas(normal, frame, 'upper'), dl = kfDeltas(normal, frame, 'lower');
    for (let i = 0; i <= 6; i++) p[i][1] += deltaAt(du, p[i][0]);
    for (let i = 7; i <= 12; i++) p[i][1] += deltaAt(dl, p[i][0]);
    return p;
}

// ---- brow: separate fill shape floating just above the upper lid ----
function browShapes(segs) {
    let shapes = [];
    function base(t) {
        let p = sampleSeg(segs, t);
        let nx = p[0] < 8 ? -0.35 : 0.35, ny = -1.0;
        let nl = Math.sqrt(nx * nx + ny * ny) || 1;
        return { x: p[0], y: p[1] - BROW_GAP, nx: nx / nl, ny: ny / nl };
    }
    // 7 tapered lashes rooted on the brow line
    for (let i = 0; i < BROW_LASH_COUNT; i++) {
        let a = base((i + 0.5) / BROW_LASH_COUNT);
        let L = BROW_LASH_LEN * (1.0 + 0.10 * Math.sin(i * 1.7));
        let bw = BROW_LASH_BASE * (0.85 + 0.30 * Math.sin(i * 2.1));
        shapes.push({ p: [[a.x - bw, a.y], [a.x + a.nx * L, a.y + a.ny * L], [a.x + bw, a.y]] });
    }
    // tall centre spike + two small side spikes
    let m = base(0.5);
    shapes.push({ p: [[m.x - BROW_SPIKE_MID_HALF, m.y], [m.x, m.y - BROW_SPIKE_MID_H], [m.x + BROW_SPIKE_MID_HALF, m.y]] });
    let s1 = base(0.32);
    shapes.push({ p: [[s1.x - BROW_SPIKE_SIDE_HALF, s1.y], [s1.x, s1.y - BROW_SPIKE_SIDE_H], [s1.x + BROW_SPIKE_SIDE_HALF, s1.y]] });
    let s2 = base(0.68);
    shapes.push({ p: [[s2.x - BROW_SPIKE_SIDE_HALF, s2.y], [s2.x, s2.y - BROW_SPIKE_SIDE_H], [s2.x + BROW_SPIKE_SIDE_HALF, s2.y]] });
    // one small curved horn at each corner, mirrored, rooted just above the corner
    let cL = segs[0][0], cR = segs[segs.length - 1][3];
    let hl = [], hr = [];
    for (let i = 0; i < BROW_HORN.length; i++) {
        hl.push([cL[0] + BROW_HORN[i][0], cL[1] - BROW_GAP + BROW_HORN[i][1]]);
        hr.push([cR[0] - BROW_HORN[i][0], cR[1] - BROW_GAP + BROW_HORN[i][1]]);
    }
    shapes.push({ p: hl }); shapes.push({ p: hr });
    return shapes;
}

function drawBrows(cr, segs, ink) {
    let shapes = browShapes(segs);
    cr.setSourceRGBA(ink[0], ink[1], ink[2], 1);
    for (let i = 0; i < shapes.length; i++) {
        let pts = shapes[i].p;
        cr.newPath(); cr.moveTo(pts[0][0], pts[0][1]);
        for (let j = 1; j < pts.length; j++) cr.lineTo(pts[j][0], pts[j][1]);
        cr.closePath(); cr.fill();
    }
}

// ---- gaze math: normalized target -> clamped pupil offset + body parallax ----
function computeTracking(upper, lower, gazeX, gazeY, happy) {
    happy = clamp01(happy || 0);
    let strength = happy > 0.001 ? TRACK_HAPPY_STRENGTH : 1.0;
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
    // body parallax: 1..2 px toward the pointer at full deflection, scaled smoothly by how far
    // the gaze leans; the pupil offset below is larger, so the pupil leads the body
    let m = Math.sqrt(gx * gx + gy * gy);
    let ux = m > 1e-6 ? gx / m : 0, uy = m > 1e-6 ? gy / m : 0;
    let k = Math.min(1, m);
    let bodyMag = (TRACK_BODY_MIN + (TRACK_BODY_MAX - TRACK_BODY_MIN) * k) * k;
    let bodyX = ux * bodyMag, bodyY = uy * bodyMag;
    let edge = hmax > 0 ? Math.min(1, Math.abs(dx) / hmax) : 0;
    let pupilScaleX = 1 - TRACK_PUPIL_NARROW * edge;
    return { dx: dx, dy: dy, bodyX: bodyX, bodyY: bodyY, pupilScaleX: pupilScaleX,
             hmax: hmax, vmax: vmax, gazeX: gx, gazeY: gy };
}

// sample the current lid 5 times (used only for tracking bounds)
function lidSamples(p, segs, lower) {
    let out = [];
    for (let i = 0; i < 5; i++) out.push(sampleSeg(segs, i / 4));
    return out;
}

// ---- main: draw the minitru eye at (ox,oy), 16-unit space scaled by (sx,sy) ----
// frames = the approved 120x50 keyframes (normal + happy1..happy4); opts.happy 0..1,
// opts.open 0..1 (lid openness / blink), opts.gazeX/gazeY -1..1.
function drawMinitruEye(cr, frames, opts) {
    opts = opts || {};
    let sx = opts.scaleX == null ? 1 : opts.scaleX, sy = opts.scaleY == null ? 1 : opts.scaleY;
    let ox = opts.ox || 0, oy = opts.oy || 0;
    let happy = clamp01(opts.happy || 0);
    let open = clamp01(opts.open == null ? 1 : opts.open);
    let normal = frames && frames.length ? frames[0] : null;
    let frame = frames && frames.length ? minitruHappyFrame(frames, happy) : null;
    if (!frame) return;

    let col = hexrgb(frame.strokeColor || '#f5f5f7');
    let fill = frame.fill && frame.fill !== 'none' ? hexrgb(frame.fill) : null;
    let ink = fill || col;

    // closed happy arch: tip UP, pink line, no pupil, same brow crown above it
    if (frame.name && /arch/.test(frame.name)) {
        let up = [], lo = [];
        for (let i = 0; i < frame.xs.length; i++) { up.push([kfX(frame.xs[i]), kfY(frame.upper[i])]); lo.push([kfX(frame.xs[i]), kfY(frame.lower[i])]); }
        let tr = computeTracking(up, lo, opts.gazeX, opts.gazeY, happy);
        let shape = up.concat(lo.slice().reverse());
        cr.save();
        cr.translate(ox + tr.bodyX, oy + tr.bodyY);
        cr.scale(sx, sy);
        cr.setLineCap(1); cr.setLineWidth(ARCH_LINE_W);
        cr.setSourceRGBA(col[0], col[1], col[2], 1);
        emitCurve(cr, shape, 1, 1, 0, 0, [0, shape.length - 1], true);
        cr.closePath(); cr.stroke();
        if (opts.drawBrows !== false) drawBrows(cr, bezierSegments(up, []), col);
        cr.restore();
        return;
    }

    // normal/happy squint body: menu almond, lid offsets from the happy keyframes
    let p = bodyPoints(open, normal, frame);
    let usegs = upperSegs(p), lsegs = lowerSegs(p);
    let upSamples = lidSamples(p, usegs, false), loSamples = lidSamples(p, lsegs, true);
    let tr = computeTracking(upSamples, loSamples, opts.gazeX, opts.gazeY, happy);

    cr.save();
    cr.translate(ox + tr.bodyX, oy + tr.bodyY);
    cr.scale(sx, sy);

    // body: filled, no outline, exact menu almond at rest
    cr.setSourceRGBA(ink[0], ink[1], ink[2], 1);
    bodyPath(cr, p);
    cr.fill();

    // pupil: CLEAR iris ring + round dot, clipped to the body (same as the menu eye)
    if (frame.pupil && opts.drawPupil !== false) {
        let pr = PUPIL_R;
        if (frame.pupil.r > 9) pr += (PUPIL_HAPPY_R - PUPIL_R) * Math.min(1, (frame.pupil.r - 9) / 2);
        let px = 8 + tr.dx, py = 8 + tr.dy;
        cr.save();
        bodyPath(cr, p); cr.clip();
        cr.setOperator(0);                                   // CLEAR
        cr.arc(px, py, PUPIL_RING_R, 0, 2 * Math.PI); cr.fill();
        cr.setOperator(2);                                   // OVER
        cr.setSourceRGBA(ink[0], ink[1], ink[2], 1);
        cr.arc(px, py, pr, 0, 2 * Math.PI); cr.fill();
        cr.restore();
    }

    // brows: separate shape above the upper lid, same ink, no outline
    if (opts.drawBrows !== false) drawBrows(cr, usegs, ink);

    cr.restore();
}

// keyframe interpolation: blend two minitru frames by `k` (ease applied by caller)
function blendFrames(a, b, k) {
    k = clamp01(k);
    function iv(arr1, arr2) { return arr1.map((v, i) => lerp(v, arr2[i], k)); }
    let fr = { name: a.name, xs: a.xs.slice(), sharp: (k >= 0.5 ? (b.sharp || []) : (a.sharp || [])).slice(),
               stroke: lerp(a.stroke || 2.5, b.stroke || 2.5, k),
               fill: k >= 1 ? b.fill : a.fill, strokeColor: k >= 0.5 ? (b.strokeColor || a.strokeColor) : (a.strokeColor || b.strokeColor),
               params: b.params || a.params || null };
    fr.upper = iv(a.upper, b.upper); fr.lower = iv(a.lower, b.lower);
    if (a.pupil && b.pupil) fr.pupil = { x: lerp(a.pupil.x, b.pupil.x, k), y: lerp(a.pupil.y, b.pupil.y, k), r: lerp(a.pupil.r, b.pupil.r, k) };
    else fr.pupil = k < 0.5 ? a.pupil : b.pupil;
    return fr;
}

// pick/blend a happy keyframe by `happy` 0..1 across normal->happy1->happy2->happy3->happy4
function minitruHappyFrame(frames, happy) {
    let h = clamp01(happy);
    let seq = frames;
    let segs = seq.length - 1; let pos = h * segs; let i = Math.min(segs - 1, Math.floor(pos)); let k = easeInOut(pos - i);
    if (h >= 1) return seq[seq.length - 1];
    if (h <= 0) return seq[0];
    return blendFrames(seq[i], seq[i + 1], k);
}

var EYE_GEOM = {
    lerp, clamp01, easeInOut, gazeAlpha, hexrgb,
    almond, almondPoints, bodyPoints, bodyPath, upperSegs, lowerSegs,
    bezierSegments, emitCurve, sampleSeg, browShapes,
    computeTracking, drawMinitruEye, blendFrames, minitruHappyFrame,
    EYE_SPACE, BODY_HALF_W, PUPIL_RING_R, PUPIL_R,
};

// dual export: Cinnamon GJS `imports` and Node/cjs `require`
if (typeof module !== 'undefined' && module.exports) module.exports = EYE_GEOM;
var __eg = EYE_GEOM;   // GJS exposes top-level vars; Cinnamon imports pick these up
