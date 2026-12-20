// node --test tests/desktop.test.mjs
// Loads config/modules/desktop/desktop.js (a QML ".pragma library" file) as plain JS.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, existsSync } from "node:fs";
import { fileURLToPath } from "node:url";

const path = (p) => fileURLToPath(new URL(p, import.meta.url));
const src = readFileSync(path("../config/modules/desktop/desktop.js"), "utf8").replace(/^\.pragma library.*$/m, "");
const names = ["GROUPS", "TYPES", "typeInfo", "typesIn", "newId", "make", "defaultLayout", "migrate", "normalize",
    "forScreen", "update", "remove", "snap", "freeSpot", "wordClock", "wordClockText", "parseCities", "zoneTime",
    "hm", "rate", "bytes", "uptime"];
const D = new Function(src + "\nreturn {" + names.join(",") + "};")();

test("word clock: Polish phrases every 5 minutes", () => {
    const cases = [
        [8, 0, "ósma"], [8, 5, "pięć po ósmej"], [8, 10, "dziesięć po ósmej"], [8, 15, "kwadrans po ósmej"],
        [8, 20, "dwadzieścia po ósmej"], [8, 25, "za pięć wpół do dziewiątej"], [8, 30, "wpół do dziewiątej"],
        [8, 35, "pięć po wpół do dziewiątej"], [8, 40, "za dwadzieścia dziewiąta"], [8, 45, "za kwadrans dziewiąta"],
        [7, 50, "za dziesięć ósma"], [7, 55, "za pięć ósma"], [0, 0, "północ"], [12, 0, "południe"],
        [13, 0, "pierwsza"], [23, 30, "wpół do dwunastej"], [11, 50, "za dziesięć dwunasta"], [12, 30, "wpół do pierwszej"],
        [0, 15, "kwadrans po dwunastej"], [20, 0, "ósma"]
    ];
    for (const [h, m, want] of cases) assert.equal(D.wordClockText(h, m), want, `${h}:${m}`);
});

test("word clock: rounds to the nearest 5 minutes, also across the hour and midnight", () => {
    assert.equal(D.wordClockText(7, 58), "ósma");
    assert.equal(D.wordClockText(8, 2), "ósma");
    assert.equal(D.wordClockText(8, 3), "pięć po ósmej");
    assert.equal(D.wordClockText(23, 58), "północ");
    assert.equal(D.wordClockText(11, 58), "południe");
    assert.deepEqual(D.wordClock(7, 50), { lead: "za dziesięć", hour: "ósma" });
});

test("registry: every type has a unique id, a group, a widget file and option defaults for its schema", () => {
    const seen = new Set();
    const groups = new Set(D.GROUPS.map(g => g.id));
    for (const t of D.TYPES) {
        assert.ok(!seen.has(t.type), t.type);
        seen.add(t.type);
        assert.ok(groups.has(t.group), t.type);
        assert.ok(existsSync(path("../config/modules/desktop/widgets/" + t.file)), t.file);
        for (const row of t.schema) assert.ok(row.key in t.options, `${t.type}.${row.key}`);
    }
    for (const g of D.GROUPS) assert.ok(D.typesIn(g.id).length > 0, g.id);
    for (const want of ["clock-cookie", "clock-digital", "clock-minimal", "clock-word", "clock-flip", "clock-world",
                        "sys-cpu", "sys-ram", "sys-disk", "sys-net", "sys-temp", "sys-battery", "sys-uptime", "sys-overview",
                        "viz-bars", "viz-wave", "viz-circle", "now-playing", "weather", "calendar", "github", "note"])
        assert.ok(D.typeInfo(want), want);
});

test("migration of the old clockWidget / githubWidget keys", () => {
    assert.deepEqual(D.migrate({ enabled: true, x: 0.5, y: 0.1 }, { enabled: true, x: 0.2, y: 0.6 }).map(w => [w.type, w.x, w.y]),
        [["clock-cookie", 0.5, 0.1], ["github", 0.2, 0.6]]);
    assert.deepEqual(D.migrate({ enabled: false }, { enabled: false }), []);
    // Absent keys: old defaults (clock on, GitHub off).
    const d = D.migrate(undefined, undefined);
    assert.equal(d.length, 1);
    assert.equal(d[0].type, "clock-cookie");
    assert.equal(d[0].x, 0.72);
    assert.equal(d[0].y, 0.22);
    assert.deepEqual(D.normalize(d), d);
});

test("normalize drops junk, dedupes ids, clamps and fills options", () => {
    const n = D.normalize([
        { id: "a", type: "clock-digital", x: 2, y: -1, scale: 9, options: { seconds: true } },
        { id: "a", type: "sys-cpu", x: 0.3, y: 0.3 },
        { type: "nope" }, null, 5,
        { id: "c", type: "note", x: "0.4", y: 0.5, screen: "DP-1" }
    ]);
    assert.equal(n.length, 3);
    assert.equal(n[0].x, 1);
    assert.equal(n[0].y, 0);
    assert.equal(n[0].scale, 2.5);
    assert.equal(n[0].options.seconds, true);
    assert.equal(n[0].options.h24, true);
    assert.notEqual(n[1].id, "a");
    assert.equal(n[2].screen, "DP-1");
    assert.equal(n[2].x, 0.4);
    assert.deepEqual(D.normalize("x"), []);
    assert.deepEqual(D.forScreen(n, "HDMI-A-1").map(w => w.id), [n[0].id, n[1].id]);
});

test("update / remove return new lists", () => {
    const l = D.defaultLayout();
    const u = D.update(l, "wclock", { x: 0.1, options: { seconds: false } });
    assert.equal(l[0].x, 0.72);
    assert.equal(u[0].x, 0.1);
    assert.equal(u[0].options.seconds, false);
    assert.equal(u[0].options.accent, "accent");
    assert.equal(D.remove(l, "wsys").length, 2);
    const m = D.make("clock-word", 0.3, 0.4, l);
    assert.equal(m.type, "clock-word");
    assert.ok(!l.some(w => w.id === m.id));
});

test("snap: grid, screen centre and other widgets' edges", () => {
    // Grid: 47 → 48 with step 24, threshold 6.
    let r = D.snap(47, 95, 100, 50, 2000, 1000, 24, 6, []);
    assert.equal(r.x, 48);
    assert.equal(r.y, 96);
    assert.deepEqual(r.guideX, []);
    // Centre of the screen wins over the grid.
    r = D.snap(948, 300, 100, 50, 2000, 1000, 24, 6, []);
    assert.equal(r.x, 950);
    assert.deepEqual(r.guideX, [1000]);
    // Left edge aligns to another widget's left edge.
    r = D.snap(503, 700, 100, 50, 2000, 1000, 24, 6, [{ x: 500, y: 100, w: 200, h: 200 }]);
    assert.equal(r.x, 500);
    assert.deepEqual(r.guideX, [500]);
    // Clamped inside the area.
    r = D.snap(1990, 990, 100, 50, 2000, 1000, 24, 6, []);
    assert.equal(r.x, 1900);
    assert.equal(r.y, 950);
});

test("freeSpot avoids existing widgets", () => {
    const W = 2560, H = 1440;
    const a = D.freeSpot(300, 200, W, H, []);
    const b = D.freeSpot(300, 200, W, H, [{ x: a.x * W, y: a.y * H, w: 300, h: 200 }]);
    assert.ok(b.x * W >= a.x * W + 300 || b.y * H >= a.y * H + 200);
});

test("world clock: city list parsing and zone time", () => {
    assert.deepEqual(D.parseCities("Tokio +9, Nowy Jork -5; Delhi +5:30, Zły, Mars +20"),
        [{ name: "Tokio", offset: 540 }, { name: "Nowy Jork", offset: -300 }, { name: "Delhi", offset: 330 }]);
    assert.deepEqual(D.parseCities("Londyn UTC+0"), [{ name: "Londyn", offset: 0 }]);
    const ms = Date.UTC(2026, 11, 20, 23, 30); // 23:30 UTC
    assert.deepEqual(D.zoneTime(ms, 540, 0), { h: 8, m: 30, dayShift: 1 });
    assert.deepEqual(D.zoneTime(ms, 540, 60), { h: 8, m: 30, dayShift: 0 });
    assert.deepEqual(D.zoneTime(ms, -300, 60), { h: 18, m: 30, dayShift: -1 });
    assert.equal(D.hm(14, 5, true), "14:05");
    assert.equal(D.hm(14, 5, false), "2:05");
    assert.equal(D.hm(0, 0, false), "12:00");
});

test("formatting", () => {
    assert.equal(D.rate(0), "0 B/s");
    assert.equal(D.rate(1500), "2 kB/s");
    assert.equal(D.rate(2.5e6), "2.5 MB/s");
    assert.equal(D.bytes(5e11), "500 GB");
    assert.equal(D.uptime(3 * 86400 + 7200), "3 d 2 godz.");
});
