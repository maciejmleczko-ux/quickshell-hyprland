.pragma library

// Performance mode (Settings.performanceMode) → effective level and the knobs it sets
// (services/Performance.qml, read through Theme and a few services).
// Pure functions, so they can be tested outside Qt: node --test tests/perf.test.mjs
//
//   "balanced" – full look: springs, parallax, shadows, 60 fps visualizer, stats every 1.5 s
//   "low"      – reduced motion + reduced transparency, no glass shadows, visualizer 30 fps,
//                no idle visualizer / equaliser animation, stats every 5 s, smaller thumbnails
//   "auto"     – "low" while running on battery (UPower), else "balanced"

var MODES = ["auto", "balanced", "low"];

function normalizeMode(mode) {
    var m = String(mode === undefined || mode === null ? "" : mode).trim().toLowerCase();
    return MODES.indexOf(m) >= 0 ? m : "auto";
}

// Effective level: "balanced" | "low".
function resolve(mode, onBattery) {
    var m = normalizeMode(mode);
    if (m === "auto") return onBattery === true ? "low" : "balanced";
    return m;
}

// Knobs of a level. Unknown levels get the balanced profile.
function profile(level) {
    var low = level === "low";
    return {
        level: low ? "low" : "balanced",
        reduceMotion: low,          // Theme.reduceMotion (springs → short fades, no parallax/spin)
        reduceTransparency: low,    // Theme.reduceTransparency (opaque glass, no card shadows)
        shadows: !low,              // GlassPanel knock-out shadows (two offscreen layers each)
        cavaFps: low ? 30 : 60,     // cava frames per second
        statsMs: low ? 5000 : 1500, // SystemStats /proc sampling interval
        thumbHeight: low ? 360 : 512 // wallpaper carousel thumbnail decode height (px)
    };
}
