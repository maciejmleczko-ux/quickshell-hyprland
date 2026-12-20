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

// Apple-style release: project where the deck would coast to (UIScrollView "normal"
// deceleration 0.998/ms → distance = v · 0.998 / (1 − 0.998) / 1000 ≈ 0.5 s · v), then snap
// to the nearest card. velocity in cards per second.
function projectedIndex(position, velocity, count) {
    if (count <= 0) return 0;
    var decel = 0.998;
    var projected = position + velocity * decel / (1 - decel) / 1000;
    return Math.max(0, Math.min(count - 1, Math.round(projected)));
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
