// eyeGeometry.js — pure Cairo eye geometry for the Ministry of Truth "minitru" eye.
// NO Cinnamon imports: this file can be unit-tested standalone (cjs + imports.gi.cairo).
//
// LOOK (normal body) is the menu eye's 16-unit almond, filled with no outline, a dark iris
// ring + round pupil dot, drawn at size/16. Happy is built from the same body style:
//   h1 normal body, iris slightly larger
//   h2 lower lid rises, covering the bottom of the iris; body tint starts going pink-white
//   h3 upper + lower lids form a stroked 1.1 smiling crescent (iris covered)
//   h4 one stroked pink arch "^", tip up, 1.5 wide, round caps; width eases 1.1 -> 1.5
// Brows are a separate fill shape above the upper lid (small gap): tall centre spike (~1.6x
// the two side spikes), 5 natural curved tapered lashes and a mirrored horn per corner. All
// follow the upper lid y so nothing floats or overlaps the crescent/arch. Animation timing and
// state stay in desklet.js.

// ---- tracking (all tunables for the gaze live here) ----
const TRACK_GAZE_LERP = 0.15;     // current gaze lerps toward target ~0.15 per 60fps frame
const TRACK_FRAME_MS = 16.667;    // 60fps reference frame for the time-based lerp
const TRACK_HMAX_FRAC = 0.40;     // pupil centre max offset, fraction of eye half-width
const TRACK_VMAX_FRAC = 0.25;     // pupil centre max offset, fraction of eye half-height
const TRACK_BODY_MIN = 1.0;       // whole-eye body parallax toward pointer (px)
const TRACK_BODY_MAX = 2.0;       // ... at full deflection
const TRACK_PUPIL_NARROW = 0.18;  // pupil narrows up to this fraction at the far edge
const TRACK_HAPPY_STRENGTH = 0.5; // tracking strength while happy

// ---- body (16-unit design space, same almond numbers as the menu eye) ----
const EYE_SPACE = 16;
const PUPIL_RING_R = 3.1;         // dark iris ring radius (opaque, reads on light glass)
const PUPIL_R = 1.5;              // resting pupil dot radius
const PUPIL_GROW = 0.2;           // h1 iris/pupil growth
const RING_GROW = 0.25;
const CRESCENT_HAPPY = 0.75;      // h3: from here on the eye is a stroked crescent
const CRESCENT_W = 1.1;           // crescent stroke width at h3
const ARCH_LINE_W = 1.5;          // h4 arch stroke width

// ---- ink ----
const BASE_INK = [0.961, 0.961, 0.969];   // #f5f5f7
const PINK_INK = [1.000, 0.435, 0.682];   // #ff6fae
const IRIS_INK = [0.100, 0.100, 0.120];   // menu-eye dark ring on its background

// ---- brows (16-unit design space) ----
const BROW_GAP = 0.55;            // gap between upper lid and every brow/lash base
const BROW_LASH_COUNT = 5;
const BROW_LASH_TS = [0.13, 0.22, 0.42, 0.60, 0.86]; // fixed slots, kept clear of the 3 spikes
const BROW_LASH_W = 0.65;         // max base width of one lash (relative units)
const BROW_LASH_TIP = 0.035;      // tapered tip
const BROW_LASH_LEN = 1.20;       // shorter than the side spikes, so the centre reads alone
const BROW_SPIKE_MID_H = 2.30;    // 1.64x the side spikes
const BROW_SPIKE_SIDE_H = 1.40;
const BROW_SPIKE_MID_W = 0.95;
const BROW_SPIKE_SIDE_W = 0.55;
const BROW_HORN_W = 0.8;
const BROW_SEED = 0x51ee71;       // fixed seed: lashes never change between frames

// body lid targets, as y offsets from the 8 centre (multiplied by the base openness).
// stage 0/1 = normal, 2 = lower lid lifts, 3 = uniform 1.1 crescent, 4 = closed arch.
const HAPPY_TARGETS = [
    { u: -5.0, us: -3.3, l: 5.0, ls: 3.3 },
    { u: -5.0, us: -3.3, l: 5.0, ls: 3.3 },
    { u: -5.0, us: -3.3, l: 1.4, ls: 1.0 },
    { u: -3.9, us: -2.7, l: -2.8, ls: -1.6 },
    { u: -3.8, us: -2.1, l: -3.4, ls: -1.8 }
];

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

// fixed-seed mulberry32: same lash geometry every frame
function makeRng(seed) {
    let a = seed >>> 0;
    return function () {
        a = (a + 0x6D2B79F5) | 0;
        let t = Math.imul(a ^ (a >>> 15), 1 | a);
        t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
}

// ---- body ----
function almond(cr, o) {
    let h = 5 * o;
    cr.moveTo(0.8, 8);
    cr.curveTo(2.7, 8 - 0.66 * h, 5.2, 8 - h, 8, 8 - h);
    cr.curveTo(10.8, 8 - h, 13.3, 8 - 0.66 * h, 15.2, 8);
    cr.curveTo(13.3, 8 + 0.66 * h, 10.8, 8 + h, 8, 8 + h);
    cr.curveTo(5.2, 8 + h, 2.7, 8 + 0.66 * h, 0.8, 8);
    cr.closePath();
}

function genericPoints(yU, yUs, yL, yLs) {
    return [
        [0.8, 8],
        [2.7, yUs], [5.2, yU], [8, yU],
        [10.8, yU], [13.3, yUs], [15.2, 8],
        [13.3, yLs], [10.8, yL], [8, yL],
        [5.2, yL], [2.7, yLs], [0.8, 8]
    ];
}

function almondPoints(o) {
    let h = 5 * clamp01(o);
    return genericPoints(8 - h, 8 - 0.66 * h, 8 + h, 8 + 0.66 * h);
}

// happy 0..1 -> 5 lid targets, eased across the 4 steps; o = base openness (blink/hover/glare)
function bodyPoints(happy, o) {
    let pos = clamp01(happy) * 4;
    let i = Math.min(3, Math.floor(pos));
    let k = easeInOut(pos - i);
    let a = HAPPY_TARGETS[i], b = HAPPY_TARGETS[i + 1];
    let u = lerp(a.u, b.u, k) * o, us = lerp(a.us, b.us, k) * o;
    let l = lerp(a.l, b.l, k) * o, ls = lerp(a.ls, b.ls, k) * o;
    return genericPoints(8 + u, 8 + us, 8 + l, 8 + ls);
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

function upperSegs(p) { return [[p[0], p[1], p[2], p[3]], [p[3], p[4], p[5], p[6]]]; }
function lowerSegs(p) { return [[p[6], p[7], p[8], p[9]], [p[9], p[10], p[11], p[12]]]; }

// ---- Catmull-Rom (kept for the keyframe blend helpers / compatibility) ----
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

// ---- tapered curved stroke (quadratic centreline, filled polygon, no outline) ----
function quadPoint(B, C, T, t) {
    let mt = 1 - t;
    return [mt * mt * B[0] + 2 * mt * t * C[0] + t * t * T[0],
            mt * mt * B[1] + 2 * mt * t * C[1] + t * t * T[1]];
}
function quadTangent(B, C, T, t) {
    let x = 2 * (1 - t) * (C[0] - B[0]) + 2 * t * (T[0] - C[0]);
    let y = 2 * (1 - t) * (C[1] - B[1]) + 2 * t * (T[1] - C[1]);
    let n = Math.sqrt(x * x + y * y) || 1;
    return [x / n, y / n];
}
function taperedCurve(B, C, T, baseW, tipW, steps) {
    let left = [], right = [];
    for (let i = 0; i <= steps; i++) {
        let t = i / steps;
        let p = quadPoint(B, C, T, t);
        let d = quadTangent(B, C, T, t);
        let nx = -d[1], ny = d[0];
        let w = lerp(baseW / 2, tipW / 2, t);
        left.push([p[0] + nx * w, p[1] + ny * w]);
        right.push([p[0] - nx * w, p[1] - ny * w]);
    }
    return left.concat(right.reverse());
}

// ---- brows/lashes ----
function lidFrame(segs, t) {
    let a = sampleSeg(segs, Math.max(0, t - 0.01));
    let b = sampleSeg(segs, Math.min(1, t + 0.01));
    let tx = b[0] - a[0], ty = b[1] - a[1];
    let n = Math.sqrt(tx * tx + ty * ty) || 1;
    tx /= n; ty /= n;
    // tangent runs left -> right; this normal points up/outward on both halves
    return { x: b[0], y: b[1], nx: ty, ny: -tx };
}

function lashProfile(t) {
    if (t < 0.7) return 0.50 + 0.50 * smoothstep(t / 0.7);   // shortest near the inner corner
    return 1.0 - 0.55 * smoothstep((t - 0.7) / 0.3);         // short again at the outer tip
}

function browShapes(segs) {
    let rng = makeRng(BROW_SEED);
    let shapes = [];

    // 5 lashes: fixed, uneven slots plus ~15% seeded jitter; uneven length; curved tapered
    let ts = [];
    for (let i = 0; i < BROW_LASH_TS.length; i++) {
        ts.push(BROW_LASH_TS[i] + (rng() - 0.5) * 0.030);
    }
    for (let i = 0; i < ts.length; i++) {
        let t = Math.max(0.07, Math.min(0.93, ts[i]));
        let f = lidFrame(segs, t);
        let outward = f.x < 8 ? -1 : 1;
        let ang = (20 + 15 * rng()) * Math.PI / 180;
        let dx = f.nx * Math.cos(ang) + outward * Math.sin(ang);
        let dy = f.ny * Math.cos(ang);
        let dn = Math.sqrt(dx * dx + dy * dy) || 1;
        dx /= dn; dy /= dn;
        let L = BROW_LASH_LEN * lashProfile(t) * (0.85 + 0.30 * rng());
        let B = [f.x, f.y - BROW_GAP];
        let T = [B[0] + dx * L, B[1] + dy * L];
        let C = [B[0] + dx * L * 0.45 + outward * L * 0.22, B[1] + dy * L * 0.45 - L * 0.05];
        shapes.push({ p: taperedCurve(B, C, T, BROW_LASH_W, BROW_LASH_TIP, 6) });
    }

    // tall centre spike + two small side spikes (same tapered fill style)
    function spike(t, L, W, tilt) {
        let f = lidFrame(segs, t);
        let outward = f.x < 8 ? -1 : 1;
        let dx = outward * tilt, dy = -1;
        let dn = Math.sqrt(dx * dx + dy * dy) || 1;
        let B = [f.x, f.y - BROW_GAP];
        let T = [B[0] + dx / dn * L, B[1] + dy / dn * L];
        let C = [B[0] + dx / dn * L * 0.45, B[1] - L * 0.45];
        shapes.push({ p: taperedCurve(B, C, T, W, BROW_LASH_TIP, 6) });
    }
    spike(0.50, BROW_SPIKE_MID_H, BROW_SPIKE_MID_W, 0.0);
    spike(0.32, BROW_SPIKE_SIDE_H, BROW_SPIKE_SIDE_W, 0.22);
    spike(0.68, BROW_SPIKE_SIDE_H, BROW_SPIKE_SIDE_W, 0.22);

    // one small curved horn per corner, mirrored exactly
    let cL = segs[0][0], cR = segs[segs.length - 1][3];
    function horn(B, C, T) { shapes.push({ p: taperedCurve(B, C, T, BROW_HORN_W, BROW_LASH_TIP, 6) }); }
    horn([cL[0], cL[1] - BROW_GAP], [cL[0] - 0.70, cL[1] - BROW_GAP - 1.35], [cL[0] - 0.50, cL[1] - BROW_GAP - 3.15]);
    horn([cR[0], cR[1] - BROW_GAP], [cR[0] + 0.70, cR[1] - BROW_GAP - 1.35], [cR[0] + 0.50, cR[1] - BROW_GAP - 3.15]);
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

function lidSamples(segs) {
    let out = [];
    for (let i = 0; i < 5; i++) out.push(sampleSeg(segs, i / 4));
    return out;
}

// ---- main: draw the minitru eye at (ox,oy), 16-unit space scaled by (sx,sy) ----
// frames is accepted for API compatibility; the body is now generated from the same almond
// style. opts.happy 0..1, opts.open 0..1 (desklet st.open), opts.gazeX/gazeY -1..1.
function drawMinitruEye(cr, frames, opts) {
    opts = opts || {};
    let sx = opts.scaleX == null ? 1 : opts.scaleX, sy = opts.scaleY == null ? 1 : opts.scaleY;
    let ox = opts.ox || 0, oy = opts.oy || 0;
    let happy = clamp01(opts.happy || 0);
    let openRaw = clamp01(opts.open == null ? 1 : opts.open);
    // desklet.js folds the happy squint into st.open; recover the blink/hover/glare openness
    // for h1's normal body without touching the animation values.
    let o = openRaw;
    if (happy > 0.001) o = clamp01(openRaw / Math.max(0.05, 1 - 0.90 * happy));

    let p = bodyPoints(happy, o);
    let usegs = upperSegs(p), lsegs = lowerSegs(p);
    let upSamples = lidSamples(usegs), loSamples = lidSamples(lsegs);
    let tr = computeTracking(upSamples, loSamples, opts.gazeX, opts.gazeY, happy);

    let tint = easeInOut(clamp01((happy - 0.18) / 0.82));
    let ink = mixRgb(BASE_INK, PINK_INK, tint);

    // h3..h4: one tinted stroked crescent/arch, tip up, round caps. The stroke TOP edge
    // stays exactly on the upper-lid curve (centreline = lid + w/2), so the crown keeps the
    // same gap and nothing overlaps it. Width eases 1.1 -> 1.5, no jump at the h3/h4 step.
    if (happy >= CRESCENT_HAPPY) {
        let k = easeInOut(clamp01((happy - CRESCENT_HAPPY) / (1 - CRESCENT_HAPPY)));
        let w = lerp(CRESCENT_W, ARCH_LINE_W, k);
        let half = w * 0.5;
        cr.save();
        cr.translate(ox + tr.bodyX, oy + tr.bodyY);
        cr.scale(sx, sy);
        cr.setLineCap(1); cr.setLineWidth(w);
        cr.setSourceRGBA(ink[0], ink[1], ink[2], 1);
        cr.newPath(); cr.moveTo(p[0][0], p[0][1] + half);
        cr.curveTo(p[1][0], p[1][1] + half, p[2][0], p[2][1] + half, p[3][0], p[3][1] + half);
        cr.curveTo(p[4][0], p[4][1] + half, p[5][0], p[5][1] + half, p[6][0], p[6][1] + half);
        cr.stroke();
        if (opts.drawBrows !== false) drawBrows(cr, usegs, ink);
        cr.restore();
        return;
    }

    cr.save();
    cr.translate(ox + tr.bodyX, oy + tr.bodyY);
    cr.scale(sx, sy);

    // body: filled, no outline; exact menu almond at rest
    cr.setSourceRGBA(ink[0], ink[1], ink[2], 1);
    bodyPath(cr, p);
    cr.fill();

    // iris: opaque dark ring + round pupil dot, clipped to the body; h1 grows it slightly.
    // Opaque (not CLEAR) so it reads on light glass instead of picking up the background.
    // As the lids close towards h3 the iris fades into the body (no dark slit -> solid
    // crescent pop at the h3 boundary); h2 itself stays at full contrast.
    let pupilVis = 1 - easeInOut(clamp01((happy - 0.55) / 0.20));
    if (opts.drawPupil !== false && pupilVis > 0.001) {
        let grow = clamp01(happy / 0.25);
        let ringR = PUPIL_RING_R + RING_GROW * grow;
        let dotR = PUPIL_R + PUPIL_GROW * grow;
        let px = 8 + tr.dx, py = 8 + tr.dy;
        cr.save();
        bodyPath(cr, p); cr.clip();
        cr.setSourceRGBA(IRIS_INK[0], IRIS_INK[1], IRIS_INK[2], pupilVis);
        cr.arc(px, py, ringR, 0, 2 * Math.PI); cr.fill();
        cr.setSourceRGBA(ink[0], ink[1], ink[2], 1);
        cr.arc(px, py, dotR, 0, 2 * Math.PI); cr.fill();
        cr.restore();
    }

    if (opts.drawBrows !== false) drawBrows(cr, usegs, ink);
    cr.restore();
}

// keyframe interpolation helpers kept for compatibility with the stored approved frames.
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

function minitruHappyFrame(frames, happy) {
    let h = clamp01(happy);
    let seq = frames;
    let segs = seq.length - 1; let pos = h * segs; let i = Math.min(segs - 1, Math.floor(pos)); let k = easeInOut(pos - i);
    if (h >= 1) return seq[seq.length - 1];
    if (h <= 0) return seq[0];
    return blendFrames(seq[i], seq[i + 1], k);
}

var EYE_GEOM = {
    lerp, clamp01, easeInOut, gazeAlpha, hexrgb, mixRgb, smoothstep,
    almond, almondPoints, bodyPoints, bodyPath, upperSegs, lowerSegs,
    bezierSegments, emitCurve, sampleSeg, lidFrame, browShapes, taperedCurve,
    computeTracking, drawMinitruEye, blendFrames, minitruHappyFrame,
    EYE_SPACE, PUPIL_RING_R, PUPIL_R, BROW_GAP, BROW_LASH_COUNT, BROW_LASH_W,
    IRIS_INK, CRESCENT_HAPPY, CRESCENT_W, ARCH_LINE_W,
};

// dual export: Cinnamon GJS `imports` and Node/cjs `require`
if (typeof module !== 'undefined' && module.exports) module.exports = EYE_GEOM;
var __eg = EYE_GEOM;
