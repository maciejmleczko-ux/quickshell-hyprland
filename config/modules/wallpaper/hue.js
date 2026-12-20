.pragma library

// Dominant colour of a wallpaper → one of eight buckets, for the colour filter of the
// wallpaper picker and the slideshow. Input: the colours of a Quickshell ColorQuantizer
// (equal-population buckets, so every colour stands for the same share of pixels).

var BUCKETS = [
    { id: "red",    name: "Czerwony",     color: "#e5484d" },
    { id: "orange", name: "Pomarańczowy", color: "#f2802f" },
    { id: "yellow", name: "Żółty",        color: "#f5c33b" },
    { id: "green",  name: "Zielony",      color: "#46a758" },
    { id: "blue",   name: "Niebieski",    color: "#3e8ef7" },
    { id: "purple", name: "Fioletowy",    color: "#8e5ad6" },
    { id: "pink",   name: "Różowy",       color: "#e8579a" },
    { id: "grey",   name: "Szary",        color: "#8b8d98" }
];

function find(id) {
    for (var i = 0; i < BUCKETS.length; i++) if (BUCKETS[i].id === id) return BUCKETS[i];
    return null;
}

function nameOf(id) {
    var b = find(id);
    return b ? b.name : "";
}

// Hue in degrees (0–360) → chromatic bucket id.
function bucketOfHue(h, l) {
    if (h < 15 || h >= 345) return l > 0.72 ? "pink" : "red";
    if (h < 40) return "orange";
    if (h < 68) return "yellow";
    if (h < 165) return "green";
    if (h < 250) return "blue";
    if (h < 290) return "purple";
    return "pink";
}

// colors: [{ r, g, b }] with channels 0–1 (QColor works as is). Returns a bucket id.
function classify(colors) {
    var n = colors ? colors.length : 0;
    if (n === 0) return "";
    var score = {};
    var chromaSum = 0;
    for (var i = 0; i < n; i++) {
        var c = colors[i];
        var r = c.r, g = c.g, b = c.b;
        var max = Math.max(r, g, b), min = Math.min(r, g, b);
        var chroma = max - min;
        var l = (max + min) / 2;
        chromaSum += chroma;
        if (chroma < 0.1) continue;          // greys, near-black, near-white
        var h;
        if (max === r) h = ((g - b) / chroma) % 6;
        else if (max === g) h = (b - r) / chroma + 2;
        else h = (r - g) / chroma + 4;
        h = (h * 60 + 360) % 360;
        var id = bucketOfHue(h, l);
        score[id] = (score[id] || 0) + chroma;
    }
    // Mostly colourless image (black & white photo, grey fog, dark minimal wallpapers).
    if (chromaSum / n < 0.09) return "grey";
    var best = "grey", bestScore = 0;
    for (var k in score) {
        if (score[k] > bestScore) { best = k; bestScore = score[k]; }
    }
    return best;
}
