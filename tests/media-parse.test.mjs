// node --test tests/media-parse.test.mjs
// Loads config/modules/media/parse.js (a QML ".pragma library" file) as plain JS.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

const src = readFileSync(fileURLToPath(new URL("../config/modules/media/parse.js", import.meta.url)), "utf8")
    .replace(/^\.pragma library.*$/m, "");
const P = new Function(src + "\nreturn { parseLrc, lineIndexAt, parseCavaLine, cavaConfig, cacheKey, localPathFromUrl };")();

test("LRC: basic synced lines are parsed and sorted", () => {
    const r = P.parseLrc("[ar:Artist]\n[ti:Song]\n[00:12.50]Second\n[00:01.00]First\n[01:02.123]Third");
    assert.equal(r.synced, true);
    assert.equal(r.meta.ar, "Artist");
    assert.equal(r.meta.ti, "Song");
    assert.deepEqual(r.lines, [{ t: 1, text: "First" }, { t: 12.5, text: "Second" }, { t: 62.123, text: "Third" }]);
});

test("LRC: several stamps per line, empty lines, CRLF, BOM", () => {
    const r = P.parseLrc("\uFEFF[00:10.00][00:30.00]Chorus\r\n[00:20.00]\r\n[00:25]Verse");
    assert.deepEqual(r.lines.map(l => [l.t, l.text]), [[10, "Chorus"], [20, ""], [25, "Verse"], [30, "Chorus"]]);
});

test("LRC: offset, colon centiseconds, hours, word stamps", () => {
    const r = P.parseLrc("[offset:+500]\n[00:10:50]A <00:10.80>b <00:11.00>c\n[1:00:00.00]Late");
    assert.equal(r.meta.offset, 500);
    assert.deepEqual(r.lines, [{ t: 10, text: "A b c" }, { t: 3599.5, text: "Late" }]);
});

test("LRC: plain lyrics fall back to unsynced", () => {
    const r = P.parseLrc("\n\nLine one\n\n\n\nLine two\n\n");
    assert.equal(r.synced, false);
    assert.deepEqual(r.lines, [{ t: -1, text: "Line one" }, { t: -1, text: "" }, { t: -1, text: "Line two" }]);
});

test("LRC: garbage input", () => {
    assert.deepEqual(P.parseLrc(null).lines, []);
    assert.equal(P.parseLrc("").lines.length, 0);
});

test("lineIndexAt: binary search", () => {
    const lines = [{ t: 1 }, { t: 5 }, { t: 5 }, { t: 9 }];
    assert.equal(P.lineIndexAt(lines, 0.5), -1);
    assert.equal(P.lineIndexAt(lines, 1), 0);
    assert.equal(P.lineIndexAt(lines, 6), 2);
    assert.equal(P.lineIndexAt(lines, 100), 3);
    assert.equal(P.lineIndexAt([], 3), -1);
    assert.equal(P.lineIndexAt(lines, NaN), -1);
});

test("cava: ascii frame with trailing delimiter", () => {
    assert.deepEqual(P.parseCavaLine("0;50;100;", 100), [0, 0.5, 1]);
    assert.deepEqual(P.parseCavaLine("10;20\n", 100), [0.1, 0.2]);
    assert.deepEqual(P.parseCavaLine("150;-;", 100), null); // "-" is not a frame
    assert.deepEqual(P.parseCavaLine("150;", 100), [1]);
});

test("cava: padding, truncation, garbage", () => {
    assert.deepEqual(P.parseCavaLine("100;", 100, 3), [1, 0, 0]);
    assert.deepEqual(P.parseCavaLine("1;2;3;4;", 4, 2), [0.25, 0.5]);
    assert.equal(P.parseCavaLine("", 100), null);
    assert.equal(P.parseCavaLine("cava: error", 100), null);
    assert.equal(P.parseCavaLine(undefined, 100), null);
});

test("cava config has raw ascii output", () => {
    const c = P.cavaConfig(32, 60, 100);
    assert.match(c, /method = raw/);
    assert.match(c, /data_format = ascii/);
    assert.match(c, /bars = 32/);
    assert.match(c, /ascii_max_range = 100/);
});

test("cacheKey and localPathFromUrl", () => {
    assert.equal(P.cacheKey("AC/DC", "Back: In Black?"), "AC_DC - Back_ In Black_");
    assert.equal(P.cacheKey("", "Solo"), "Solo");
    assert.equal(P.localPathFromUrl("file:///home/u/Music/a%20b.flac"), "/home/u/Music/a b.flac");
    assert.equal(P.localPathFromUrl("https://x/y.mp3"), "");
});
