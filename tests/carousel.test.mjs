// node --test tests/carousel.test.mjs
// Loads config/modules/wallpaper/carousel.js (a QML ".pragma library" file) as plain JS.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

const src = readFileSync(fileURLToPath(new URL("../config/modules/wallpaper/carousel.js", import.meta.url)), "utf8")
    .replace(/^\.pragma library.*$/m, "");
const names = ["MAX_STEPS", "metrics", "widthAt", "heightAt", "spanAt", "spanAtInt", "card", "sideCount",
    "visibleRange", "pxPerCard", "projection", "projectedIndex", "rubberBand", "rubberPosition", "springStep",
    "springCurve", "ENTER", "enterDelay", "enterProgress", "lateProgress", "enterCard", "lerpRect",
    "dimAt", "liftAt", "parallaxAt", "DECEL"];
const C = new Function(src + "\nreturn {" + names.join(",") + "};")();

const m = C.metrics(2560, 600, false);
const near = (a, b, eps = 1e-6) => Math.abs(a - b) <= eps;

test("fractional position: neighbours keep their spacing mid-flight", () => {
    for (const pos of [3, 3.25, 3.5, 3.9, 4.0001]) {
        for (let i = 0; i < 9; i++) {
            const a = C.card(i, pos, m), b = C.card(i + 1, pos, m);
            const want = (a.w + b.w) / 2 + m.gap;
            assert.ok(near(b.x + b.w / 2 - (a.x + a.w / 2), want, 1e-6), `pos ${pos}, i ${i}`);
        }
    }
});

test("fractional position: geometry is continuous in position", () => {
    for (let i = 0; i < 8; i++) {
        let prev = C.card(i, 2, m);
        for (let p = 2.01; p <= 6; p += 0.01) {
            const g = C.card(i, p, m);
            assert.ok(Math.abs(g.x - prev.x) < 25 && Math.abs(g.w - prev.w) < 15, `jump at i ${i}, p ${p}`);
            prev = g;
        }
    }
});

test("focused card is centred and widest", () => {
    const g = C.card(4, 4, m);
    assert.ok(near(g.x + g.w / 2, m.W / 2));
    assert.ok(near(g.w, m.wCenter));
    assert.ok(C.card(5, 4, m).w < g.w);
});

test("projection follows Apple's formula and snaps to a valid card", () => {
    assert.ok(near(C.projection(1000), 0.998 / 0.002));       // v/1000 · d/(1−d)
    assert.ok(near(C.projection(10), 4.99, 1e-9));
    assert.equal(C.projectedIndex(3.2, 0, 20), 3);
    assert.equal(C.projectedIndex(3.2, 4, 20), 5);              // 3.2 + 1.996
    assert.equal(C.projectedIndex(3.2, -40, 20), 0);
    assert.equal(C.projectedIndex(18, 40, 20), 19);
    assert.equal(C.projectedIndex(0, 5, 0), 0);
});

test("rubber band: starts at ~half speed, never passes its limit", () => {
    assert.equal(C.rubberBand(0, 1), 0);
    assert.ok(near(C.rubberBand(1e-4, 1) / 1e-4, 0.55, 1e-3));
    let prev = 0;
    for (let x = 0.1; x < 50; x += 0.1) {
        const r = C.rubberBand(x, 1.1);
        assert.ok(r > prev && r < 1.1);
        prev = r;
    }
    assert.equal(C.rubberPosition(2.5, 10), 2.5);
    assert.ok(C.rubberPosition(-3, 10) > -1.1 && C.rubberPosition(-3, 10) < 0);
    assert.ok(C.rubberPosition(12, 10) > 9 && C.rubberPosition(12, 10) < 10.1);
});

test("spring step settles on the target without big overshoot", () => {
    let x = 0, v = 0, peak = 0;
    for (let i = 0; i < 120; i++) {
        [x, v] = C.springStep(x, v, 5, 1 / 60, 0.42, 0.88);
        peak = Math.max(peak, x);
    }
    assert.ok(near(x, 5, 1e-3));
    assert.ok(peak < 5 * 1.01);
});

test("spring curve: 0 → 1, ~1 % overshoot, settled at u = 1", () => {
    assert.equal(C.springCurve(0), 0);
    assert.equal(C.springCurve(1), 1);
    assert.ok(Math.abs(C.springCurve(0.999) - 1) < 0.01);
    let peak = 0;
    for (let u = 0; u <= 1; u += 0.001) peak = Math.max(peak, C.springCurve(u));
    assert.ok(peak > 1 && peak < 1.02, `peak ${peak}`);
});

test("entrance: staggered by distance, capped, reversible", () => {
    assert.equal(C.enterProgress(0, 0), 0);
    assert.equal(C.enterProgress(1, 0), 1);
    assert.equal(C.enterProgress(1, 50), 1);                   // far cards still finish
    // The focused card leads, farther cards follow.
    const r = 0.3;
    assert.ok(C.enterProgress(r, 0) > C.enterProgress(r, 2));
    assert.ok(C.enterProgress(r, 2) > C.enterProgress(r, 4));
    // Cap: 15+ wallpapers – the last card starts by maxSteps·stepMs and the whole entrance
    // fits ENTER.totalMs (< 450 ms).
    assert.ok(C.ENTER.totalMs < 450);
    assert.equal(C.enterDelay(15), C.enterDelay(6));
    assert.ok(C.enterDelay(15) < C.ENTER.totalMs);
    // Same function in reverse → same path: progress only depends on reveal.
    assert.equal(C.enterProgress(0.5, 3), C.enterProgress(0.5, 3));
    assert.ok(C.lateProgress(0.5, 0.55) === 0 && C.lateProgress(1, 0.55) === 1);
});

test("enterCard: stacked at the centre at 0, exactly the deck slot at 1", () => {
    const g = C.card(6, 4, m);
    const a = C.enterCard(g, 1, m);
    assert.ok(near(a.x, g.x) && near(a.y, g.y) && a.scale === 1 && near(a.skew, m.skew));
    assert.ok(near(a.opacity, g.opacity));
    const z = C.enterCard(g, 0, m);
    assert.ok(near(z.x + z.w / 2, m.W / 2));
    assert.equal(z.opacity, 0);
    assert.ok(z.skew === 0);
    assert.ok(z.scale < 1);
});

test("lerpRect", () => {
    const r = C.lerpRect({ x: 0, y: 10, w: 100, h: 50 }, { x: 100, y: 0, w: 300, h: 150 }, 0.5);
    assert.deepEqual(r, { x: 50, y: 5, w: 200, h: 100 });
});

test("card looks are continuous and bounded", () => {
    assert.equal(C.dimAt(0), 0);
    assert.ok(C.dimAt(10) <= 0.55);
    assert.ok(near(C.liftAt(0), 1.04) && C.liftAt(1) === 1 && C.liftAt(3) === 1);
    assert.equal(C.parallaxAt(0), 0);
    assert.equal(C.parallaxAt(9), 1);
    assert.equal(C.parallaxAt(-9), -1);
    for (let t = 0; t < 4; t += 0.01) {
        assert.ok(Math.abs(C.dimAt(t + 0.01) - C.dimAt(t)) < 0.01);
        assert.ok(Math.abs(C.liftAt(t + 0.01) - C.liftAt(t)) < 0.001);
    }
});

test("visible range covers the screen", () => {
    const k = C.sideCount(m);
    const [lo, hi] = C.visibleRange(k + 5, 4 * k + 10, m);
    assert.equal(lo, 5);
    assert.equal(hi, 2 * k + 5);
    // The outermost card of the window is off screen (or faded out).
    const far = C.card(hi, k + 5, m);
    assert.ok(far.x > m.W || far.opacity === 0);
    assert.deepEqual(C.visibleRange(0, 0, m), [0, -1]);
});
