.pragma library

// Layout math of the wallpaper carousel (WallpaperCarousel.qml). Pure functions, so they can
// be checked outside Qt (node). Every card i sits at offset d = i − position from the centre
// (position is a float index that springs between cards); t = |d|.
//
//   width   t ∈ [0, 1]: wCenter → wSide (linear), t > 1: wSide shrinking 6 % per card (max 4)
//   height  h0 · (1 − 0.075 · min(t, 4))  – smaller toward the edges
//   drop    h0 · 0.035 · min(t, 4)        – and a little lower
//   centre  W/2 ± F(t), F = piecewise-linear interpolation of the cumulative spacing
//           F(k) = F(k−1) + (w(k−1) + w(k)) / 2 + gap
// Because w and F are both linear between integers, two neighbours are always exactly
// (w₁ + w₂)/2 + gap apart, also mid-flight (position = 0.5 …), so the deck never jitters.

var MAX_STEPS = 4;

// W = carousel width, h0 = height of the centre card, portrait = tall monitor.
function metrics(W, h0, portrait) {
    var wCenter = Math.min(h0 * (portrait ? 0.78 : 1.5), W * (portrait ? 0.66 : 0.46));
    var wSide = Math.max(h0 * (portrait ? 0.24 : 0.2), Math.min(56, W * 0.12));
    return {
        W: W,
        h0: h0,
        wCenter: wCenter,
        wSide: wSide,
        gap: -wSide * 0.12,           // negative: neighbours overlap a little, like a fanned deck
        shrinkH: 0.075,
        shrinkW: 0.06,
        drop: 0.035,
        skew: Math.tan(-12 * Math.PI / 180)   // horizontal shear (x += skew · (y − h/2))
    };
}

function widthAt(t, m) {
    if (t <= 1) return m.wCenter + (m.wSide - m.wCenter) * t;
    return m.wSide * (1 - m.shrinkW * Math.min(t - 1, MAX_STEPS));
}

function heightAt(t, m) {
    return m.h0 * (1 - m.shrinkH * Math.min(t, MAX_STEPS));
}

// Cumulative distance of the card centre from the carousel centre at integer offset k.
function spanAtInt(k, m) {
    var f = 0;
    for (var j = 1; j <= k; j++) f += (widthAt(j - 1, m) + widthAt(j, m)) / 2 + m.gap;
    return f;
}

function spanAt(t, m) {
    var k = Math.floor(t);
    var a = spanAtInt(k, m);
    var frac = t - k;
    if (frac <= 0) return a;
    var b = a + (widthAt(k, m) + widthAt(k + 1, m)) / 2 + m.gap;
    return a + (b - a) * frac;
}

// Geometry of card `i` for the current `position`. x/y = top-left inside the carousel item
// (whose height is h0 · (1 + drop · MAX_STEPS)), z: centre on top, opacity fades at the edges.
function card(i, position, m) {
    var d = i - position;
    var t = Math.abs(d);
    var w = widthAt(t, m);
    var h = heightAt(t, m);
    var cx = m.W / 2 + (d < 0 ? -1 : 1) * spanAt(t, m);
    var y = (m.h0 - h) / 2 + m.h0 * m.drop * Math.min(t, MAX_STEPS);
    // Fade toward the edges of the screen (by the card's centre) and hide slivers: a card
    // whose sheared outline is less than 40 % on screen fades out.
    var lean = Math.abs(m.skew) * h / 2;
    var e = Math.abs(cx - m.W / 2) / (m.W / 2);
    var fade = Math.max(0, Math.min(1, (1.15 - e) / 0.3));
    var left = cx - w / 2 - lean, right = cx + w / 2 + lean;
    var onScreen = Math.max(0, Math.min(right, m.W) - Math.max(left, 0)) / (right - left);
    var opacity = Math.min(fade, Math.min(1, onScreen / 0.4));
    return {
        x: cx - w / 2,
        y: y,
        w: w,
        h: h,
        z: 1000 - Math.round(t * 10),
        t: t,
        opacity: opacity
    };
}

// How many cards fit on one side of the centre card (+1 so cards slide in from outside).
function sideCount(m) {
    var n = 0;
    while (n < 60 && spanAtInt(n, m) - widthAt(n, m) / 2 < m.W / 2 + m.wSide) n++;
    return n + 1;
}

// Indices that need a delegate: [lo, hi] (inclusive), or [0, -1] when count is 0.
function visibleRange(position, count, m) {
    if (count <= 0) return [0, -1];
    var k = sideCount(m);
    return [Math.max(0, Math.floor(position) - k), Math.min(count - 1, Math.ceil(position) + k)];
}

// Pixels of drag per card: dragging the centre card by its own half-width plus the
// neighbour's half-width moves the deck by one card, so the deck follows the pointer.
function pxPerCard(m) {
    return Math.max(40, spanAtInt(1, m) * 0.5);
}

// ------------------------------------------------------------- card looks --
// All continuous in t (distance from the centre, fractional while the deck moves), so a
// card brightens, lifts and loses its parallax exactly as fast as it travels.

function smoothstep(a, b, x) {
    var u = Math.max(0, Math.min(1, (x - a) / (b - a)));
    return u * u * (3 - 2 * u);
}

// Black overlay on the side cards (0 at the centre, 0.55 max).
function dimAt(t) {
    return Math.min(0.55, t * 0.32 + 0.08 * smoothstep(0.3, 0.7, t));
}

// Scale of the card: the focused one is lifted toward the viewer (1.04).
var LIFT = 0.04;
function liftAt(t) {
    return 1 + LIFT * (1 - smoothstep(0, 1, t));
}

// Parallax inside a card, −1 … 1 for signed offset d = i − position. The image is drawn
// `pad` wider on both sides and shifted by −pad·(1 + parallaxAt(d)), i.e. against the
// card's motion, so the picture seems to sit a little deeper than the card frame.
function parallaxAt(d) {
    return Math.max(-1, Math.min(1, d / 1.5));
}

// ------------------------------------------------------------------ motion --

// UIScrollView "normal" deceleration rate (per ms).
var DECEL = 0.998;

// Apple's projection: where a flick with `velocity` (units per second) would coast to under
// exponential deceleration `decel` per ms: v / 1000 · d / (1 − d)  (≈ 0.5 s · v for 0.998).
function projection(velocity, decel) {
    var d = decel === undefined ? DECEL : decel;
    return velocity / 1000 * d / (1 - d);
}

// Apple-style release: project where the deck would coast to, then snap to the nearest
// card. velocity in cards per second.
function projectedIndex(position, velocity, count) {
    if (count <= 0) return 0;
    var projected = position + projection(velocity);
    return Math.max(0, Math.min(count - 1, Math.round(projected)));
}

// Rubber band past the first / last card (UIScrollView): `over` = how far the finger went
// past the end, `dim` = the limit the band approaches, c = 0.55. f(0) = 0, f'(0) = c,
// f(∞) → dim, so the first pixels follow the finger at about half speed and it never runs off.
function rubberBand(over, dim) {
    if (over <= 0) return 0;
    var c = 0.55;
    return (1 - 1 / (over * c / dim + 1)) * dim;
}

// Clamp a dragged / wheeled position into [0, count − 1] with a rubber band at both ends.
function rubberPosition(p, count) {
    var last = Math.max(0, count - 1);
    if (p < 0) return -rubberBand(-p, 1.1);
    if (p > last) return last + rubberBand(p - last, 1.1);
    return p;
}

// One step of a damped spring (semi-implicit Euler, a few sub-steps per frame).
// response = period in seconds, dampingRatio = ζ. Returns [x, v].
function springStep(x, v, target, dt, response, dampingRatio) {
    var omega = 2 * Math.PI / response;
    var k = omega * omega;
    var c = 2 * dampingRatio * omega;
    var steps = Math.max(1, Math.ceil(dt / 0.004));
    var h = dt / steps;
    for (var s = 0; s < steps; s++) {
        v += (k * (target - x) - c * v) * h;
        x += v * h;
    }
    return [x, v];
}

// Step response of a damped spring (ζ = 0.82, ~1 % overshoot) on normalised time u ∈ [0, 1]:
// 0 at u = 0, settled (< 0.6 % off) at u = 1 and exactly 1 after it. Used where a spring has
// to fit a fixed time budget (the staggered entrance), so the same curve can be played
// backwards on exit – the cards leave along the path they came in.
var CURVE_ZETA = 0.82;
function springCurve(u) {
    if (u <= 0) return 0;
    if (u >= 1) return 1;
    var z = CURVE_ZETA;
    var w = 5.2 / z;                       // e^(−ζω) ≈ 0.55 % left at u = 1
    var wd = w * Math.sqrt(1 - z * z);
    return 1 - Math.exp(-z * w * u) * (Math.cos(wd * u) + z * w / wd * Math.sin(wd * u));
}

// ---------------------------------------------------------------- entrance --
//
// The stage has one linear driver `reveal` (0 → 1 in ENTER.totalMs when opening, back in
// ≈ 60 % of that when closing; reversing mid-way continues from the current value). Every
// card maps it to its own progress: it starts `stepMs` later per card of distance from the
// focused one (capped at maxSteps, so 15+ wallpapers still finish within totalMs) and then
// follows springCurve. Played backwards the far cards fold in first, the focused one last.

var ENTER = { totalMs: 440, stepMs: 30, maxSteps: 5 };

function enterDelay(dist) {
    return Math.min(Math.abs(dist), ENTER.maxSteps) * ENTER.stepMs;
}

// Progress (0 … ~1.01) of a card `dist` cards away from the focused one at `reveal` (0 … 1).
function enterProgress(reveal, dist) {
    var dur = ENTER.totalMs - ENTER.maxSteps * ENTER.stepMs;
    var u = (reveal * ENTER.totalMs - enterDelay(dist)) / dur;
    return springCurve(Math.max(0, Math.min(1, u)));
}

// Progress of a group that comes in after the cards (caption, key hints): starts at `from`
// of the reveal, eased out. Linear in reverse, so it is the first thing to go on exit.
function lateProgress(reveal, from) {
    var u = Math.max(0, Math.min(1, (reveal - from) / (1 - from)));
    return 1 - Math.pow(1 - u, 3);
}

function clamp01(x) { return Math.max(0, Math.min(1, x)); }
function lerp(a, b, t) { return a + (b - a) * t; }

// Geometry of a card on its way in: e = 0 – stacked small and upright behind the focused
// card, e = 1 – its place in the fanned deck (g = card()). Position, scale and shear all
// grow out of the centre, so the deck fans out like a hand of cards; the shear eases in.
// Returns { x, y, w, h, scale, skew, opacity } (x/y/w/h unscaled; scale is around the centre).
function enterCard(g, e, m) {
    var cx = g.x + g.w / 2;
    var ex = m.W / 2 + (cx - m.W / 2) * e;
    return {
        x: ex - g.w / 2,
        y: g.y + (1 - e) * m.h0 * 0.06,
        w: g.w,
        h: g.h,
        scale: 0.86 + 0.14 * e,
        skew: m.skew * e,
        opacity: g.opacity * clamp01(e * 1.8)
    };
}

// Linear interpolation of two rects {x, y, w, h} (the apply morph: card → screen).
function lerpRect(a, b, t) {
    return { x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t), w: lerp(a.w, b.w, t), h: lerp(a.h, b.h, t) };
}
