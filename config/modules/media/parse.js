.pragma library
// Pure parsers for the media panel (no QML types): LRC lyrics and cava raw ASCII frames.
// Used by services/Lyrics.qml and services/Cava.qml; tested by tests/media-parse.test.mjs
// (the test loads this file as plain JS, so keep it free of QML-only syntax).

// ── LRC ─────────────────────────────────────────────────────────────────────
// Returns { synced, lines: [{ t, text }], meta: { ar, ti, al, offset } }.
//   synced = true  → every line has t (seconds, ≥ 0), sorted by t;
//   synced = false → plain text, t = -1 for every line.
// Handles: several stamps per line ("[00:12.00][01:30.50]text"), [mm:ss], [mm:ss.x],
// [mm:ss.xx], [mm:ss.xxx], [mm:ss:xx] (centiseconds), hours ("[1:02:03.00]"), [offset:±ms] (positive =
// lyrics shown earlier, as in the LRC spec), enhanced word stamps "<00:12.30>" (stripped),
// CRLF line ends and a BOM.
function parseLrc(src) {
    const meta = { ar: "", ti: "", al: "", offset: 0 };
    const out = [];
    const plain = [];
    if (typeof src !== "string") return { synced: false, lines: [], meta: meta };
    const rows = src.replace(/^\uFEFF/, "").split(/\r?\n|\r/);
    // [h:mm:ss.xx] only with a dot after the third group; [mm:ss:xx] = centiseconds.
    const stampRe = /^\[(\d{1,3}):(\d{1,2})(?::(\d{1,2})\.(\d{1,3})|[.:](\d{1,3}))?\]/;
    const metaRe = /^\[([a-zA-Z#]+):(.*)\]\s*$/;
    let anyStamp = false;

    for (const raw of rows) {
        let line = raw.trim();
        if (line === "") { plain.push(""); continue; }
        const stamps = [];
        let m;
        while ((m = stampRe.exec(line)) !== null) {
            let h = 0, mi, s, frac = m[3] !== undefined ? m[4] : m[5];
            if (m[3] !== undefined) {           // [h:mm:ss.xx]
                h = parseInt(m[1], 10); mi = parseInt(m[2], 10); s = parseInt(m[3], 10);
            } else {
                mi = parseInt(m[1], 10); s = parseInt(m[2], 10);
            }
            let t = h * 3600 + mi * 60 + s;
            if (frac !== undefined) t += parseInt(frac, 10) / Math.pow(10, frac.length);
            stamps.push(t);
            line = line.slice(m[0].length);
        }
        if (stamps.length === 0) {
            const mm = metaRe.exec(line);
            if (mm) {
                const key = mm[1].toLowerCase();
                const val = mm[2].trim();
                if (key === "offset") {
                    const o = parseInt(val, 10);
                    if (!isNaN(o)) meta.offset = o;
                } else if (key in meta) {
                    meta[key] = val;
                }
                continue;
            }
            plain.push(stripWordStamps(line));
            continue;
        }
        anyStamp = true;
        const text = stripWordStamps(line).trim();
        for (const t of stamps) out.push({ t: t, text: text });
    }

    if (!anyStamp) {
        // Plain lyrics: trim leading/trailing blank lines, collapse runs of blanks to one.
        const lines = [];
        for (const p of plain) {
            if (p === "" && (lines.length === 0 || lines[lines.length - 1].text === "")) continue;
            lines.push({ t: -1, text: p });
        }
        while (lines.length > 0 && lines[lines.length - 1].text === "") lines.pop();
        return { synced: false, lines: lines, meta: meta };
    }

    const shift = meta.offset / 1000;
    for (const l of out) l.t = Math.max(0, Math.round((l.t - shift) * 1000) / 1000);
    // Stable sort by time (Array.prototype.sort is stable in V4 / ES2019+).
    out.sort((a, b) => a.t - b.t);
    return { synced: true, lines: out, meta: meta };
}

function stripWordStamps(s) {
    return s.replace(/<\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?>/g, "").replace(/\s{2,}/g, " ");
}

// Index of the line being sung at `pos` seconds: the last line with t ≤ pos,
// -1 before the first line (binary search, lines sorted by t).
function lineIndexAt(lines, pos) {
    if (!lines || lines.length === 0 || !(pos >= lines[0].t)) return -1;
    let lo = 0, hi = lines.length - 1;
    while (lo < hi) {
        const mid = (lo + hi + 1) >> 1;
        if (lines[mid].t <= pos) lo = mid; else hi = mid - 1;
    }
    return lo;
}

// ── cava ────────────────────────────────────────────────────────────────────
// One raw ASCII frame "12;45;100;" (bar_delimiter ';', ascii_max_range = max) → numbers
// in 0..1. Returns null for a line that is not a frame (empty, garbage), so a caller can
// keep the previous values. `count` (optional) pads / truncates to exactly that many bars.
function parseCavaLine(line, max, count) {
    if (typeof line !== "string") return null;
    const s = line.trim();
    if (s === "" || !/^[\d;\s]+$/.test(s)) return null;
    const m = max > 0 ? max : 100;
    const parts = s.split(";");
    const vals = [];
    for (const p of parts) {
        if (p.trim() === "") continue;
        const n = parseInt(p, 10);
        vals.push(isNaN(n) ? 0 : Math.max(0, Math.min(1, n / m)));
    }
    if (vals.length === 0) return null;
    if (count > 0) {
        while (vals.length < count) vals.push(0);
        if (vals.length > count) vals.length = count;
    }
    return vals;
}

// cava config text for raw ASCII output on stdout.
function cavaConfig(bars, framerate, max) {
    return [
        "[general]",
        "framerate = " + framerate,
        "bars = " + bars,
        "autosens = 1",
        "sleep_timer = 0",
        "",
        "[output]",
        "method = raw",
        "raw_target = /dev/stdout",
        "data_format = ascii",
        "ascii_max_range = " + max,
        "bar_delimiter = 59",
        "frame_delimiter = 10",
        "channels = mono",
        "mono_option = average",
        "",
        "[smoothing]",
        "noise_reduction = 77",
        ""
    ].join("\n");
}

// Cache file name for a track: "<artist> - <title>" with path-unsafe characters replaced.
function cacheKey(artist, title) {
    const clean = s => (s || "").replace(/[\/\\\u0000-\u001f:*?"<>|]+/g, "_").replace(/\s+/g, " ").trim();
    const a = clean(artist), t = clean(title);
    const key = (a !== "" ? a + " - " : "") + t;
    return key.slice(0, 180);
}

// Pull a local file path out of an MPRIS xesam:url ("file:///home/x/a%20b.flac" → "/home/x/a b.flac").
function localPathFromUrl(url) {
    if (typeof url !== "string" || !url.startsWith("file://")) return "";
    try {
        return decodeURIComponent(url.slice(7).replace(/^localhost/, ""));
    } catch (e) {
        return "";
    }
}
