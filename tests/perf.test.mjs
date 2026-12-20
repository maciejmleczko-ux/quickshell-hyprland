// node --test tests/perf.test.mjs
// Loads config/services/perf.js (a QML ".pragma library" file) as plain JS.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

const path = (p) => fileURLToPath(new URL(p, import.meta.url));
const src = readFileSync(path("../config/services/perf.js"), "utf8").replace(/^\.pragma library.*$/m, "");
const P = new Function(src + "\nreturn { MODES, normalizeMode, resolve, profile };")();

test("mode normalisation", () => {
    assert.deepEqual(P.MODES, ["auto", "balanced", "low"]);
    assert.equal(P.normalizeMode("LOW "), "low");
    assert.equal(P.normalizeMode("balanced"), "balanced");
    for (const bad of [undefined, null, "", "turbo", 3, {}]) assert.equal(P.normalizeMode(bad), "auto", String(bad));
});

test("resolve: auto follows the battery, explicit modes win", () => {
    assert.equal(P.resolve("auto", true), "low");
    assert.equal(P.resolve("auto", false), "balanced");
    assert.equal(P.resolve(undefined, true), "low");
    assert.equal(P.resolve("auto", undefined), "balanced");
    assert.equal(P.resolve("low", false), "low");
    assert.equal(P.resolve("balanced", true), "balanced");
    assert.equal(P.resolve("garbage", true), "low");
});

test("profiles", () => {
    const b = P.profile("balanced"), l = P.profile("low");
    assert.equal(b.reduceMotion, false);
    assert.equal(b.shadows, true);
    assert.equal(b.cavaFps, 60);
    assert.equal(b.statsMs, 1500);
    assert.equal(b.thumbHeight, 512);
    assert.equal(l.reduceMotion, true);
    assert.equal(l.reduceTransparency, true);
    assert.equal(l.shadows, false);
    assert.equal(l.cavaFps, 30);
    assert.equal(l.statsMs, 5000);
    assert.ok(l.thumbHeight < b.thumbHeight);
    assert.deepEqual(P.profile("whatever"), b);
});
