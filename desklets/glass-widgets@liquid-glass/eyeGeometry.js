// eye-geometry.js — pure Cairo eye geometry for the Ministry of Truth "minitru" eye.
// NO Cinnamon imports: this file can be unit-tested standalone (cjs + imports.gi.cairo).
//
// Ported faithfully from the approved previews (/tmp/opencode/eye-v4, eye-keyframes.json):
//  - Catmull-Rom lid spline through 5 fixed-x samples, corner -> corner, -> cubic bezier;
//    corners sharp; optional `sharp` index list for a crisp apex.
//  - lashes / spikes / horns GENERATED from the upper-lid curve at draw time (no stored point
//    lists); parameters `count/length/tilt/base_width`; base on the curve; direction = outward
//    normal tilted away from centre; slight length variation; both horns mirror; no corner blob.
//  - keyframes normal + happy1..happy4 (minitru viewBox 120x50); 60 fps ease-in-out blend.
//  - single closed shape (upper + reversed lower, shared corners); fill + stroke; pupil clipped.
// viewBox 120x50 is scaled to the actual widget size. Existing tracking/blink/shake are applied
// by the caller; this file only produces geometry/drawing.

// ---- static look matched to the live menu eye (extension.js `almond` + pupil) ----
const MENU_STROKE = 1.5;        // round-cap line width (scaled by size/16); body itself is FILLED, no outline
const MENU_LASH_W = 0.70;       // lash main pass width; second thin pass *0.5
const PUPIL_IRIS = 3.1;         // CLEAR cut-out iris radius (relative), then ring + dot
const HAPPY_ARCH_W = 1.5;       // happy closed arch stroke width, round caps (like menu closed-lid line)
const HALO_ALPHA = 0.40;        // optional glow alpha (unused on minitru body; kept for parity)

// ---- tracking (smooth gaze, aperture clamp, parallax, narrowing) ----
const TRACK_GAZE_LERP = 0.15;     // current gaze lerps to target ~0.15/frame @60fps
const TRACK_HMAX_FRAC = 0.40;     // pupil center max offset, fraction of eye half-width
const TRACK_VMAX_FRAC = 0.25;     // pupil center max offset, fraction of eye half-height
const BODY_SHIFT_MIN = 1.0;       // whole-eye body shift toward pointer (units)
const BODY_SHIFT_MAX = 2.0;
const PUPIL_EXTRA = 0.6;          // pupil shifts this much more than body (fraction)
const PUPIL_NARROW = 0.18;        // pupil slightly narrower near far edge
const HAPPY_TRACK = 0.5;          // tracking strength while happy

function lerp(a, b, t) { return a + (b - a) * t; }
function clamp01(x) { return x < 0 ? 0 : x > 1 ? 1 : x; }
function easeInOut(x) { x = clamp01(x); return x * x * (3 - 2 * x); }
function hexrgb(h) {
    h = (h || '#ffffff').replace('#', '');
    if (h.length === 3) h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2];
    return [parseInt(h.substr(0, 2), 16) / 255, parseInt(h.substr(2, 2), 16) / 255, parseInt(h.substr(4, 2), 16) / 255];
}

// ---- Catmull-Rom -> cubic bezier ----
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

// ---- generated ornaments from the upper-lid curve ----
function ornamentsFromUpper(upperXs, upperYs, sharp, params, scaleX, scaleY) {
    params = params || { count: 7, length: 5, tilt: 0.5, base_width: 1.4 };
    let count = params.count || 7, length = params.length || 5, tilt = params.tilt == null ? 0.5 : params.tilt;
    let baseW = params.base_width == null ? (params.baseWidth || 1.4) : params.base_width;
    let pts = [];
    for (let i = 0; i < upperXs.length; i++) pts.push([upperXs[i], upperYs[i]]);
    let segs = bezierSegments(pts, sharp || []);
    let xmid = (upperXs[0] + upperXs[upperXs.length - 1]) / 2.0;
    let lashes = [], spikes = [], horns = [];

    function anchor(t) {
        let p = sampleSeg(segs, t);
        let horiz = p[0] < xmid - 1e-6 ? -1 : (p[0] > xmid + 1e-6 ? 1 : 0);
        let nx = horiz * 0.35, ny = -1.0, nl = Math.sqrt(nx * nx + ny * ny) || 1; nx /= nl; ny /= nl;
        return { x: p[0], y: p[1], nx: nx, ny: ny };
    }
    // 7 tapered lashes, evenly spaced, slight length variation, tilted outward
    for (let i = 0; i < count; i++) {
        let a = anchor((i + 0.5) / count);
        let L = length * (1.0 + 0.25 * Math.sin(i * 1.7)), bw = baseW / 2.0;
        lashes.push({ p: [[a.x - bw, a.y], [a.x + a.nx * L * (tilt + 0.4), a.y + a.ny * L], [a.x + bw, a.y]] });
    }
    // tall center triangle + two small side triangles, on top of upper lid
    let mid = anchor(0.5); spikes.push({ p: [[mid.x - 4, mid.y], [mid.x, mid.y - 12], [mid.x + 4, mid.y]] });
    let s32 = anchor(0.32); spikes.push({ p: [[s32.x - 2.5, s32.y], [s32.x, s32.y - 6], [s32.x + 2.5, s32.y]] });
    let s68 = anchor(0.68); spikes.push({ p: [[s68.x - 2.5, s68.y], [s68.x, s68.y - 6], [s68.x + 2.5, s68.y]] });
    // one curved horn per corner, base overlapping corner, mirrored, tapered, up + outward, no blob
    let xL = pts[0][0], yL = pts[0][1], xR = pts[pts.length - 1][0], yR = pts[pts.length - 1][1];
    horns.push({ p: [[xL - 1.5, yL + 0.5], [xL - 5, yL - 3], [xL - 6, yL - 8], [xL - 3, yL - 8]] });
    horns.push({ p: [[xR + 1.5, yR + 0.5], [xR + 5, yR - 3], [xR + 6, yR - 8], [xR + 3, yR - 8]] });

    function sc(it) { let poly = it.p || it; return { p: poly.map(q => [q[0] * scaleX, q[1] * scaleY]) }; }
    return { lashes: lashes.map(sc), spikes: spikes.map(sc), horns: horns.map(sc) };
}

function fillPoly(cr, pts, ox, oy) {
    if (!pts.length) return;
    cr.newPath(); cr.moveTo(ox + pts[0][0], oy + pts[0][1]);
    for (let i = 1; i < pts.length; i++) cr.lineTo(ox + pts[i][0], oy + pts[i][1]);
    cr.closePath(); cr.fill();
}

// ---- main: draw one keyframe at (ox,oy), viewBox scaled to (vwScaleX,vhScaleY); tracking added by caller ----
function drawMinitruEye(cr, fr, opts) {
    opts = opts || {};
    let sx = opts.scaleX == null ? 1 : opts.scaleX, sy = opts.scaleY == null ? 1 : opts.scaleY;
    let ox = opts.ox || 0, oy = opts.oy || 0;
    let xs = fr.xs, upper = [], lower = [];
    for (let i = 0; i < xs.length; i++) { upper.push([xs[i], fr.upper[i]]); lower.push([xs[i], fr.lower[i]]); }
    let sharp = fr.sharp || [];
    let shape = upper.concat(lower.slice().reverse());
    let allSharp = [0, shape.length - 1].concat(sharp);

    let col = hexrgb(fr.strokeColor || '#f5f5f7');
    let fill = fr.fill && fr.fill !== 'none' ? hexrgb(fr.fill) : null;

    // ---- tracking: smooth gaze, aperture clamp, parallax, narrowing (happy = half strength) ----
    let happy = clamp01(opts.happy || 0);
    let trackStrength = happy > 0.001 ? HAPPY_TRACK : 1.0;
    // smoothed by caller; clamp here. normalized -1..1
    let gazeX = (opts.gazeX == null ? (opts.pupilDx || 0) : opts.gazeX); gazeX = gazeX < -1 ? -1 : gazeX > 1 ? 1 : gazeX;
    gazeY = (opts.gazeY == null ? (opts.pupilDy || 0) : opts.gazeY); gazeY = gazeY < -1 ? -1 : gazeY > 1 ? 1 : gazeY;
    gazeX *= trackStrength; gazeY *= trackStrength;
    let minX = upper[0][0], maxX = upper[upper.length - 1][0];
    let halfW = (maxX - minX) / 2.0;
    let topMin = Math.min.apply(null, upper.map(p => p[1])), botMax = Math.max.apply(null, lower.map(p => p[1]));
    let halfH = (botMax - topMin) / 2.0;
    let hmax = TRACK_HMAX_FRAC * halfW, vmax = TRACK_VMAX_FRAC * halfH;
    // clamp pupil-center offset to an ellipse inside the lids
    let dx = gazeX * hmax, dy = gazeY * vmax;
    let e = (hmax > 0 ? dx * dx / (hmax * hmax) : 0) + (vmax > 0 ? dy * dy / (vmax * vmax) : 0);
    if (e > 1) { let s = 1 / Math.sqrt(e); dx *= s; dy *= s; }
    // body shift toward pointer, small; pupil shifts more than body; ornaments follow body only
    let bodyShift = BODY_SHIFT_MIN + (BODY_SHIFT_MAX - BODY_SHIFT_MIN) * 0.5;
    let bodyX = gazeX * bodyShift, bodyY = gazeY * bodyShift;
    let pupilDx = dx + gazeX * hmax * PUPIL_EXTRA + (opts.pupilDxExtra || 0);
    let pupilDy = dy + gazeY * vmax * PUPIL_EXTRA + (opts.pupilDyExtra || 0);
    let pupilScaleX = 1 - PUPIL_NARROW * (hmax > 0 ? Math.min(1, Math.abs(dx) / hmax) : 0);

    // HAPPY closed arch: tip UP, stroked line HAPPY_ARCH_W round caps, no pupil/fill (like menu closed-lid line)
    if (opts.happyArch || (fr.name && /arch/.test(fr.name))) {
        let sscale = Math.min(sx, sy);
        cr.save(); cr.translate(ox + bodyX, oy + bodyY); cr.setLineCap(1); cr.setLineWidth(HAPPY_ARCH_W * sscale);
        if (fill) cr.setSourceRGBA(fill[0], fill[1], fill[2], 1); else cr.setSourceRGBA(col[0], col[1], col[2], 1);
        cr.newPath(); cr.moveTo(shape[0][0] * sx, shape[0][1] * sy); emitCurve(cr, shape, sx, sy, 0, 0, allSharp, false); cr.closePath(); cr.stroke();
        // ornaments still on top, filled
        let orn = ornamentsFromUpper(upper.map(p=>p[0]), upper.map(p=>p[1]), sharp, fr.params || null, sx, sy); let sp = orn.spikes.concat(orn.horns);
        for (let i=0;i<sp.length;i++) fillPoly(cr, sp[i].p, 0, 0);
        cr.setLineWidth(MENU_LASH_W * sscale);
        for (let i=0;i<orn.lashes.length;i++){ let pts=orn.lashes[i].p; cr.newPath(); cr.moveTo(pts[0][0],pts[0][1]); for(let j=1;j<pts.length;j++)cr.lineTo(pts[j][0],pts[j][1]); cr.stroke(); }
        cr.restore(); return;
    }

    let sscale = Math.min(sx, sy); let scale16 = sscale;   // menu uses s=size/16; we pass explicit scale
    let CLEAR = (opts.cairo && opts.cairo.Operator) ? opts.cairo.Operator.CLEAR : 0;
    let OVER = (opts.cairo && opts.cairo.Operator) ? opts.cairo.Operator.OVER : 2;

    // ---- menu-eye matching style: FILLED body, no outline; spikes+horns same fill, no outline; round caps ----
    cr.save(); cr.translate(ox, oy);
    cr.translate(bodyX, bodyY);                       // body parallax; ornaments drawn after this follow body only
    cr.setLineCap(1);                                 // ROUND caps
    cr.setSourceRGBA(col[0], col[1], col[2], 1);
    cr.newPath(); cr.moveTo(shape[0][0] * sx, shape[0][1] * sy);
    emitCurve(cr, shape, sx, sy, 0, 0, allSharp, false); cr.closePath();
    if (fill) cr.setSourceRGBA(fill[0], fill[1], fill[2], 1); else cr.setSourceRGBA(col[0], col[1], col[2], 1);
    cr.fill();                                        // FILLED body, NOT stroked

    // generated ornaments (spikes + horns + lashes): need the body's clip region for pupil order;
    // menu draws pupil inside clip; we clip for pupil, restore, then draw ornaments on top.
    // pupil: cut-out iris (CLEAR) + ring + dot, clipped to eye shape; centre clamped inside aperture
    if (fr.pupil && opts.drawPupil !== false) {
        let p = fr.pupil; let px0 = p.x + pupilDx + (opts.pupilDx || 0), py0 = p.y + pupilDy + (opts.pupilDy || 0);
        let ry = p.r * sscale, rx = ry * pupilScaleX; let isc = PUPIL_IRIS * sscale; let iris = Math.max(isc, ry);   // ring clear radius
        cr.save();
        cr.newPath(); cr.moveTo(shape[0][0] * sx, shape[0][1] * sy); emitCurve(cr, shape, sx, sy, 0, 0, allSharp, false); cr.closePath(); cr.clip();
        // CLEAR operator: cut a hole for the iris/ring (menu uses setOperator(0)). NOTE: on a translucent
        // card background this punches transparent; caller should verify CLEAR output.
        cr.setOperator(CLEAR); cr.newPath(); cr.arc(px0 * sx, py0 * sy, iris, 0, 2 * Math.PI); cr.fill();
        cr.setOperator(OVER);
        // ring + dot (pupil) on top, same ink as body
        if (fill) cr.setSourceRGBA(fill[0], fill[1], fill[2], 1); else cr.setSourceRGBA(col[0], col[1], col[2], 1);
        cr.newPath(); cr.save(); cr.translate(px0 * sx, py0 * sy); cr.scale(rx / (ry || 1), 1); cr.arc(0, 0, ry, 0, 2 * Math.PI); cr.fill(); cr.restore();
        cr.restore();
    }

    // ornaments on top, follow body only; filled same colour as body, NO outline
    if (fill) cr.setSourceRGBA(fill[0], fill[1], fill[2], 1); else cr.setSourceRGBA(col[0], col[1], col[2], 1);
    let orn = ornamentsFromUpper(upper.map(p => p[0]), upper.map(p => p[1]), sharp, fr.params || null, sx, sy);
    let sp = orn.spikes.concat(orn.horns);
    for (let i = 0; i < sp.length; i++) fillPoly(cr, sp[i].p, 0, 0);   // spikes + horns filled, no outline
    // lashes as thin strokes 0.7/0.5 (menu lash style), round caps, same colour
    cr.setLineWidth(MENU_LASH_W * sscale); cr.setLineCap(1);
    for (let i = 0; i < orn.lashes.length; i++) { let pts = orn.lashes[i].p; cr.newPath(); cr.moveTo(pts[0][0], pts[0][1]); for (let j=1;j<pts.length;j++) cr.lineTo(pts[j][0], pts[j][1]); cr.stroke(); }
    cr.restore();
}

// keyframe interpolation: blend two minitru frames by `k` (ease applied by caller); ornaments regenerated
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

// pick/blend a happy keyframe by `happy` 0..1 across normal->happy1->happy2->happy3->happy4; `t` drives 60fps ease elsewhere
function minitruHappyFrame(frames, happy) {
    let h = clamp01(happy);
    let seq = frames; // [normal, happy1, happy2, happy3, happy4]
    let segs = seq.length - 1; let pos = h * segs; let i = Math.min(segs - 1, Math.floor(pos)); let k = easeInOut(pos - i);
    if (h >= 1) return seq[seq.length - 1];
    if (h <= 0) return seq[0];
    return blendFrames(seq[i], seq[i + 1], k);
}

var EYE_GEOM = {
    lerp, clamp01, easeInOut, hexrgb,
    bezierSegments, emitCurve, sampleSeg, ornamentsFromUpper,
    drawMinitruEye, blendFrames, minitruHappyFrame,
};

// dual export: Cinnamon GJS `imports` and Node/cjs `require`
if (typeof module !== 'undefined' && module.exports) module.exports = EYE_GEOM;
var __eg = EYE_GEOM;   // GJS exposes top-level vars; Cinnamon imports pick these up
// for Cinnamon `imports` modules, individual names are exported implicitly by `var`/`function`.
