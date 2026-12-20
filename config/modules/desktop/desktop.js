.pragma library

// Desktop widget model and helpers (DesktopWidgets.qml, WidgetLayer.qml, DesktopEditor.qml).
// Pure functions, so they can be tested outside Qt: node --test tests/desktop.test.mjs
//
// A widget in Settings.desktopWidgets:
//   { id: "w3k9", type: "clock-digital", x: 0.7, y: 0.2, scale: 1, screen: null, options: {} }
// x / y = top-left corner as a fraction of the screen (0..1), scale = 0.6..2 on top of the
// screen's size factor, screen = monitor name or null (every monitor).

// ── Registry ─────────────────────────────────────────────────────────────────
// file: QML file in widgets/, w / h: size at scale 1 (logical px before Theme.px / screen factor),
// options: defaults, schema: rows of the options popover
//   kind "bool" | "choice" (choices: [[value, label]…]) | "text" | "multiline" | "accent" | "cities"
var GROUPS = [
    { id: "clock", name: "Zegary" },
    { id: "system", name: "System" },
    { id: "audio", name: "Audio" },
    { id: "other", name: "Inne" }
];

var ACCENT_ROW = { key: "accent", label: "Kolor", kind: "accent" };

var TYPES = [
    { type: "clock-cookie", group: "clock", name: "Zegar „ciastko”", icon: 0xF0150, file: "ClockCookie.qml", w: 240, h: 240,
      options: { seconds: true, accent: "accent" },
      schema: [{ key: "seconds", label: "Kropka sekund", kind: "bool" }, ACCENT_ROW] },
    { type: "clock-digital", group: "clock", name: "Zegar cyfrowy", icon: 0xF0E97, file: "ClockDigital.qml", w: 360, h: 150,
      options: { seconds: false, h24: true, date: true, accent: "accent" },
      schema: [{ key: "seconds", label: "Sekundy", kind: "bool" },
               { key: "h24", label: "Format", kind: "choice", choices: [[true, "24 h"], [false, "12 h"]] },
               { key: "date", label: "Data", kind: "bool" }, ACCENT_ROW] },
    { type: "clock-minimal", group: "clock", name: "Zegar minimalny", icon: 0xF1454, file: "ClockMinimal.qml", w: 200, h: 200,
      options: { seconds: true, ticks: true, accent: "accent" },
      schema: [{ key: "seconds", label: "Wskazówka sekund", kind: "bool" },
               { key: "ticks", label: "Kreski godzin", kind: "bool" }, ACCENT_ROW] },
    { type: "clock-word", group: "clock", name: "Zegar słowny", icon: 0xF0284, file: "ClockWord.qml", w: 380, h: 150,
      options: { accent: "accent" },
      schema: [ACCENT_ROW] },
    { type: "clock-flip", group: "clock", name: "Zegar klapkowy", icon: 0xF03A5, file: "ClockFlip.qml", w: 340, h: 140,
      options: { seconds: false, h24: true, accent: "accent" },
      schema: [{ key: "seconds", label: "Sekundy", kind: "bool" },
               { key: "h24", label: "Format", kind: "choice", choices: [[true, "24 h"], [false, "12 h"]] }, ACCENT_ROW] },
    { type: "clock-world", group: "clock", name: "Zegar światowy", icon: 0xF01E7, file: "ClockWorld.qml", w: 360, h: 150,
      options: { cities: "Tokio +9, Nowy Jork -5, Londyn +0", accent: "accent" },
      schema: [{ key: "cities", label: "Miasta", kind: "cities" }, ACCENT_ROW] },

    { type: "sys-overview", group: "system", name: "Przegląd systemu", icon: 0xF0A07, file: "SysOverview.qml", w: 340, h: 210,
      options: { accent: "accent" },
      schema: [ACCENT_ROW] },
    { type: "sys-cpu", group: "system", name: "Procesor", icon: 0xF0EE0, file: "SysCpu.qml", w: 220, h: 220,
      options: { sparkline: true, accent: "accent" },
      schema: [{ key: "sparkline", label: "Wykres", kind: "bool" }, ACCENT_ROW] },
    { type: "sys-ram", group: "system", name: "Pamięć", icon: 0xF035B, file: "SysRam.qml", w: 220, h: 220,
      options: { sparkline: true, accent: "alt" },
      schema: [{ key: "sparkline", label: "Wykres", kind: "bool" }, ACCENT_ROW] },
    { type: "sys-disk", group: "system", name: "Dysk", icon: 0xF02CA, file: "SysDisk.qml", w: 220, h: 220,
      options: { mount: "/", accent: "accent" },
      schema: [{ key: "mount", label: "Punkt montowania", kind: "text" }, ACCENT_ROW] },
    { type: "sys-net", group: "system", name: "Sieć", icon: 0xF04E2, file: "SysNet.qml", w: 320, h: 150,
      options: { accent: "accent" },
      schema: [ACCENT_ROW] },
    { type: "sys-temp", group: "system", name: "Temperatura", icon: 0xF050F, file: "SysTemp.qml", w: 220, h: 220,
      options: { accent: "auto" },
      schema: [ACCENT_ROW] },
    { type: "sys-battery", group: "system", name: "Bateria", icon: 0xF0079, file: "SysBattery.qml", w: 220, h: 220,
      options: { accent: "auto" },
      schema: [ACCENT_ROW] },
    { type: "sys-uptime", group: "system", name: "Czas pracy", icon: 0xF0996, file: "SysUptime.qml", w: 260, h: 110,
      options: { accent: "accent" },
      schema: [ACCENT_ROW] },

    { type: "viz-bars", group: "audio", name: "Wizualizer – słupki", icon: 0xF0128, file: "VizBars.qml", w: 420, h: 150,
      options: { mirrored: false, card: true, accent: "accent" },
      schema: [{ key: "mirrored", label: "Lustrzane", kind: "bool" },
               { key: "card", label: "Tło karty", kind: "bool" }, ACCENT_ROW] },
    { type: "viz-wave", group: "audio", name: "Wizualizer – fala", icon: 0xF095B, file: "VizWave.qml", w: 420, h: 150,
      options: { card: true, accent: "accent" },
      schema: [{ key: "card", label: "Tło karty", kind: "bool" }, ACCENT_ROW] },
    { type: "viz-circle", group: "audio", name: "Wizualizer – okładka", icon: 0xF0025, file: "VizCircle.qml", w: 280, h: 280,
      options: { art: true, accent: "accent" },
      schema: [{ key: "art", label: "Okładka w środku", kind: "bool" }, ACCENT_ROW] },
    { type: "now-playing", group: "audio", name: "Teraz gra", icon: 0xF075A, file: "NowPlaying.qml", w: 380, h: 130,
      options: { accent: "accent" },
      schema: [ACCENT_ROW] },

    { type: "weather", group: "other", name: "Pogoda", icon: 0xF0595, file: "WeatherWidget.qml", w: 300, h: 170,
      options: { forecast: true, accent: "accent" },
      schema: [{ key: "forecast", label: "Prognoza", kind: "bool" }, ACCENT_ROW] },
    { type: "calendar", group: "other", name: "Kalendarz", icon: 0xF0E17, file: "CalendarWidget.qml", w: 280, h: 280,
      options: { weekNumbers: false, accent: "accent" },
      schema: [{ key: "weekNumbers", label: "Numery tygodni", kind: "bool" }, ACCENT_ROW] },
    { type: "note", group: "other", name: "Karteczka", icon: 0xF039B, file: "NoteWidget.qml", w: 240, h: 200,
      options: { text: "Kliknij koło zębate,\nżeby zmienić treść.", color: "warn" },
      schema: [{ key: "text", label: "Treść", kind: "multiline" },
               { key: "color", label: "Kolor", kind: "choice",
                 choices: [["warn", "Żółta"], ["good", "Zielona"], ["accent", "Niebieska"], ["bad", "Różowa"]] }] },
    { type: "github", group: "other", name: "GitHub", icon: 0xF02A4, file: "GithubWidget.qml", w: 900, h: 260,
      options: {},
      schema: [] }
];

function typeInfo(type) {
    for (var i = 0; i < TYPES.length; i++) if (TYPES[i].type === type) return TYPES[i];
    return null;
}

function typesIn(group) {
    return TYPES.filter(function (t) { return t.group === group; });
}

function copy(o) { return o === undefined ? undefined : JSON.parse(JSON.stringify(o)); }

function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }

function round4(v) { return Math.round(v * 10000) / 10000; }

// Short random id ("w" + 6 base-36 chars), unique within `list`.
function newId(list) {
    var taken = {};
    (list || []).forEach(function (w) { if (w && w.id) taken[w.id] = true; });
    for (;;) {
        var id = "w" + Math.floor(Math.random() * 2176782336).toString(36);
        if (!taken[id]) return id;
    }
}

function make(type, x, y, list, extra) {
    var info = typeInfo(type);
    var w = { id: newId(list), type: type, x: round4(clamp(Number(x) || 0, 0, 1)), y: round4(clamp(Number(y) || 0, 0, 1)),
              scale: 1, screen: null, options: copy(info ? info.options : {}) };
    if (extra) for (var k in extra) w[k] = extra[k];
    return w;
}

// Layout for a new installation (no settings.json yet).
function defaultLayout() {
    return [
        { id: "wclock", type: "clock-cookie", x: 0.72, y: 0.2, scale: 1, screen: null, options: copy(typeInfo("clock-cookie").options) },
        { id: "wsys", type: "sys-overview", x: 0.05, y: 0.18, scale: 1, screen: null, options: copy(typeInfo("sys-overview").options) },
        { id: "wviz", type: "viz-bars", x: 0.05, y: 0.72, scale: 1, screen: null, options: copy(typeInfo("viz-bars").options) }
    ];
}

// Old settings (≤ 0.3): clockWidget / githubWidget { enabled, x, y } → the widget list.
// Missing objects use the old defaults (clock on at 0.72 / 0.22, GitHub off).
function migrate(clockWidget, githubWidget) {
    var out = [];
    var c = clockWidget && typeof clockWidget === "object" ? clockWidget : { enabled: true, x: 0.72, y: 0.22 };
    var g = githubWidget && typeof githubWidget === "object" ? githubWidget : { enabled: false, x: 0.06, y: 0.56 };
    if (c.enabled !== false)
        out.push({ id: "wclock", type: "clock-cookie", x: num(c.x, 0.72), y: num(c.y, 0.22), scale: 1, screen: null,
                   options: copy(typeInfo("clock-cookie").options) });
    if (g.enabled === true)
        out.push({ id: "wgithub", type: "github", x: num(g.x, 0.06), y: num(g.y, 0.56), scale: 1, screen: null, options: {} });
    return out;
}

function num(v, d) {
    var n = Number(v);
    return isFinite(n) && v !== null && v !== "" ? clamp(n, 0, 1) : d;
}

// Clean list read from the settings file: unknown types and broken entries are dropped,
// ids are made unique, numbers clamped, options merged over the type's defaults.
function normalize(list) {
    if (!Array.isArray(list)) return [];
    var out = [];
    var seen = {};
    for (var i = 0; i < list.length; i++) {
        var w = list[i];
        if (!w || typeof w !== "object") continue;
        var info = typeInfo(w.type);
        if (!info) continue;
        var id = typeof w.id === "string" && w.id !== "" && !seen[w.id] ? w.id : newId(out.concat(list));
        seen[id] = true;
        var opts = copy(info.options) || {};
        if (w.options && typeof w.options === "object") for (var k in w.options) opts[k] = w.options[k];
        var s = Number(w.scale);
        out.push({ id: id, type: w.type, x: num(w.x, 0.5), y: num(w.y, 0.5),
                   scale: isFinite(s) && s > 0 ? clamp(s, 0.5, 2.5) : 1,
                   screen: typeof w.screen === "string" && w.screen !== "" ? w.screen : null,
                   options: opts });
    }
    return out;
}

// Widgets shown on monitor `screenName` (screen null = every monitor).
function forScreen(list, screenName) {
    return (list || []).filter(function (w) { return !w.screen || w.screen === screenName; });
}

// Returns a new list with widget `id` changed by `patch` (shallow; options merged).
function update(list, id, patch) {
    return (list || []).map(function (w) {
        if (w.id !== id) return w;
        var n = copy(w);
        for (var k in patch) {
            if (k === "options") { n.options = n.options || {}; for (var o in patch.options) n.options[o] = patch.options[o]; }
            else n[k] = patch[k];
        }
        return n;
    });
}

function remove(list, id) {
    return (list || []).filter(function (w) { return w.id !== id; });
}

// ── Snapping ─────────────────────────────────────────────────────────────────
// Snaps a rectangle being dragged (x, y, w, h in px) inside a W × H area:
//   1. to other widgets' edges and centres and to the screen centre (shows a guide),
//   2. otherwise to the soft grid (`step` px).
// `others` = [{ x, y, w, h }]. Returns { x, y, guideX: [px…], guideY: [px…] }.
function snap(x, y, w, h, W, H, step, threshold, others) {
    var res = { x: x, y: y, guideX: [], guideY: [] };
    var bestX = threshold + 1, bestY = threshold + 1, gx = null, gy = null;
    var lines = { x: [W / 2], y: [H / 2] };
    (others || []).forEach(function (o) {
        lines.x.push(o.x, o.x + o.w / 2, o.x + o.w);
        lines.y.push(o.y, o.y + o.h / 2, o.y + o.h);
    });
    // Our anchors: left, centre, right / top, middle, bottom.
    [[0, x], [w / 2, x + w / 2], [w, x + w]].forEach(function (a) {
        lines.x.forEach(function (l) {
            var d = Math.abs(a[1] - l);
            if (d < bestX) { bestX = d; res.x = l - a[0]; gx = l; }
        });
    });
    [[0, y], [h / 2, y + h / 2], [h, y + h]].forEach(function (a) {
        lines.y.forEach(function (l) {
            var d = Math.abs(a[1] - l);
            if (d < bestY) { bestY = d; res.y = l - a[0]; gy = l; }
        });
    });
    if (gx !== null && bestX <= threshold) res.guideX.push(gx);
    else res.x = step > 0 && Math.abs(Math.round(x / step) * step - x) <= threshold ? Math.round(x / step) * step : x;
    if (gy !== null && bestY <= threshold) res.guideY.push(gy);
    else res.y = step > 0 && Math.abs(Math.round(y / step) * step - y) <= threshold ? Math.round(y / step) * step : y;
    res.x = clamp(res.x, 0, Math.max(0, W - w));
    res.y = clamp(res.y, 0, Math.max(0, H - h));
    return res;
}

// Free spot for a new widget of size w × h: scans a coarse grid from the top-left of the
// middle area and returns the first place that doesn't overlap `others` (fractions 0..1).
function freeSpot(w, h, W, H, others) {
    var step = Math.max(24, Math.round(Math.min(W, H) / 18));
    for (var yy = Math.round(H * 0.12); yy + h <= H * 0.9; yy += step) {
        for (var xx = Math.round(W * 0.06); xx + w <= W * 0.94; xx += step) {
            var hit = (others || []).some(function (o) {
                return xx < o.x + o.w + 16 && xx + w + 16 > o.x && yy < o.y + o.h + 16 && yy + h + 16 > o.y;
            });
            if (!hit) return { x: round4(xx / W), y: round4(yy / H) };
        }
    }
    return { x: round4(clamp((W - w) / 2 / W, 0, 1)), y: round4(clamp((H - h) / 2 / H, 0, 1)) };
}

// ── Clocks ───────────────────────────────────────────────────────────────────
var HOURS_NOM = ["dwunasta", "pierwsza", "druga", "trzecia", "czwarta", "piąta", "szósta", "siódma",
                 "ósma", "dziewiąta", "dziesiąta", "jedenasta"];
var HOURS_LOC = ["dwunastej", "pierwszej", "drugiej", "trzeciej", "czwartej", "piątej", "szóstej", "siódmej",
                 "ósmej", "dziewiątej", "dziesiątej", "jedenastej"];

// Polish spoken time, rounded to 5 minutes: 7:50 → "za dziesięć ósma", 8:05 → "pięć po ósmej",
// 8:30 → "wpół do dziewiątej", 0:00 → "północ", 12:00 → "południe".
// Returns { lead, hour } (lead may be ""), so the widget can set the hour bigger.
function wordClock(h, m) {
    var t = Math.round((h * 60 + m) / 5) * 5;
    t = ((t % 1440) + 1440) % 1440;
    var hh = Math.floor(t / 60), mm = t % 60;
    var cur = hh % 12, next = (hh + 1) % 12;
    if (mm === 0 && hh === 0) return { lead: "", hour: "północ" };
    if (mm === 0 && hh === 12) return { lead: "", hour: "południe" };
    switch (mm) {
    case 0: return { lead: "", hour: HOURS_NOM[cur] };
    case 5: return { lead: "pięć po", hour: HOURS_LOC[cur] };
    case 10: return { lead: "dziesięć po", hour: HOURS_LOC[cur] };
    case 15: return { lead: "kwadrans po", hour: HOURS_LOC[cur] };
    case 20: return { lead: "dwadzieścia po", hour: HOURS_LOC[cur] };
    case 25: return { lead: "za pięć wpół do", hour: HOURS_LOC[next] };
    case 30: return { lead: "wpół do", hour: HOURS_LOC[next] };
    case 35: return { lead: "pięć po wpół do", hour: HOURS_LOC[next] };
    case 40: return { lead: "za dwadzieścia", hour: HOURS_NOM[next] };
    case 45: return { lead: "za kwadrans", hour: HOURS_NOM[next] };
    case 50: return { lead: "za dziesięć", hour: HOURS_NOM[next] };
    default: return { lead: "za pięć", hour: HOURS_NOM[next] };
    }
}

function wordClockText(h, m) {
    var w = wordClock(h, m);
    return w.lead ? w.lead + " " + w.hour : w.hour;
}

// "Tokio +9, Nowy Jork -5, Londyn +0, Delhi +5:30" → [{ name, offset (minutes) }] (max 4).
function parseCities(s) {
    var out = [];
    String(s || "").split(/[,;\n]/).forEach(function (part) {
        var m = /^\s*(.*?)\s*(?:UTC|GMT)?\s*([+\-−])\s*(\d{1,2})(?::(\d{2}))?\s*$/.exec(part);
        if (!m || !m[1]) return;
        var sign = m[2] === "+" ? 1 : -1;
        var off = sign * (Number(m[3]) * 60 + Number(m[4] || 0));
        if (Math.abs(off) > 14 * 60) return;
        out.push({ name: m[1], offset: off });
    });
    return out.slice(0, 4);
}

// Wall time at UTC offset `offsetMin` for the instant `ms`: { h, m, dayShift } where
// dayShift is -1 / 0 / +1 compared with the local date.
function zoneTime(ms, offsetMin, localOffsetMin) {
    var d = new Date(ms + offsetMin * 60000);
    var local = new Date(ms + localOffsetMin * 60000);
    var day = Math.floor(d.getTime() / 86400000) - Math.floor(local.getTime() / 86400000);
    return { h: d.getUTCHours(), m: d.getUTCMinutes(), dayShift: day };
}

function pad2(n) { return (n < 10 ? "0" : "") + n; }

// "14:05" / "2:05" (12 h) ; suffix handled by the caller.
function hm(h, m, h24) {
    var hh = h24 ? h : ((h % 12) || 12);
    return (h24 ? pad2(hh) : String(hh)) + ":" + pad2(m);
}

// ── Formatting ───────────────────────────────────────────────────────────────
function rate(bps) {
    if (!(bps > 0)) return "0 B/s";
    if (bps >= 1e9) return (bps / 1e9).toFixed(1) + " GB/s";
    if (bps >= 1e6) return (bps / 1e6).toFixed(bps >= 1e8 ? 0 : 1) + " MB/s";
    if (bps >= 1e3) return Math.round(bps / 1e3) + " kB/s";
    return Math.round(bps) + " B/s";
}

function bytes(b) {
    if (b >= 1e12) return (b / 1e12).toFixed(2) + " TB";
    if (b >= 1e9) return (b / 1e9).toFixed(b >= 1e11 ? 0 : 1) + " GB";
    return Math.round(b / 1e6) + " MB";
}

function uptime(s) {
    var d = Math.floor(s / 86400), h = Math.floor((s % 86400) / 3600), m = Math.floor((s % 3600) / 60);
    if (d > 0) return d + " d " + h + " godz.";
    if (h > 0) return h + " godz. " + m + " min";
    return m + " min";
}
