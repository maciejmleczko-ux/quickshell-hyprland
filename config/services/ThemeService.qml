pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../common"

// Colour themes. A theme = palette + paired wallpaper, defined in a JSON file:
//   built-in:  <shell>/themes/*.json
//   your own:  ~/.config/hyprshell/themes/*.json   (same "id" as a built-in one overrides it)
//
//   {
//     "id": "my-theme", "name": "My theme", "dark": true, "order": 100,
//     "wallpaper": "~/Pictures/Wallpapers/foo.jpg",   // absolute, ~/…, or relative to the JSON file
//     "colors": { "bg": "#1e1e2e", "bgAlt": "#181825", "surface": "#313244", "surfaceHi": "#45475a",
//                 "fg": "#cdd6f4", "fgDim": "#a6adc8", "accent": "#89b4fa", "accentAlt": "#cba6f7",
//                 "good": "#a6e3a1", "warn": "#f9e2af", "bad": "#f38ba8", "islandBg": "#000000" }
//   }
//
// Modes:
//   "preset"    – colours from the selected theme; picking another wallpaper keeps the colours.
//   "wallpaper" – colours are derived from the current wallpaper (ColorQuantizer) and follow it.
//
// State: ~/.local/state/hyprshell/theme.json  { "theme": "<id>", "mode": "preset", "colors": {…} }
// ("colors" caches the last palette so the shell starts with the right colours immediately.)
//
// From the terminal / Hyprland binds:  qs -c hyprshell ipc call theme <function>
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (root.home + "/.config")
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (root.home + "/.local/state")
    readonly property string stateFile: root.stateHome + "/hyprshell/theme.json"
    readonly property string builtinDir: Quickshell.shellPath("themes")
    readonly property string userDir: root.configHome + "/hyprshell/themes"

    readonly property string defaultTheme: "catppuccin-mocha"

    // Also recolour Hyprland window borders (hyprctl keyword) on every theme change.
    property bool syncHyprBorders: true

    // Loaded themes, sorted: [{ id, name, dark, order, wallpaper, colors, file, builtin }]
    property var themes: []
    readonly property var themeIds: root.themes.map(t => t.id)

    // Selected preset id (kept while in "wallpaper" mode, so switching back is easy).
    readonly property string current: store.theme || root.defaultTheme
    // "preset" | "wallpaper"
    readonly property string mode: store.mode === "wallpaper" ? "wallpaper" : "preset"
    readonly property var currentTheme: root.find(root.current)

    // Palette derived from the current wallpaper (null until computed). Computed while in
    // "wallpaper" mode and while the appearance or settings panel is open (for the "Z tapety" card).
    property var wallpaperPalette: null

    property bool ready: false

    // --------------------------------------------------------------- helpers --

    function find(id: string): var {
        for (const t of root.themes) if (t.id === id) return t;
        return null;
    }

    function expand(p: string, baseDir: string): string {
        if (!p) return "";
        if (p === "~") return root.home;
        if (p.startsWith("~/")) return root.home + p.slice(1);
        if (p.startsWith("file://")) return decodeURIComponent(p.slice(7));
        if (p.startsWith("/")) return p;
        // Relative to the JSON file; normalise "a/b/../c".
        const parts = (baseDir + "/" + p).split("/");
        const out = [];
        for (const s of parts) {
            if (s === "..") out.pop();
            else if (s !== "." && s !== "") out.push(s);
        }
        return "/" + out.join("/");
    }

    // Prefer the copy in the wallpaper folder (install.sh copies the bundled wallpapers there),
    // so the wallpaper grid shows it as selected.
    function wallpaperFor(t: var): string {
        if (!t || !t.wallpaper) return "";
        const name = Wallpaper.fileName(t.wallpaper);
        const inDir = Wallpaper.wallpaperDir + "/" + name;
        if (Array.from(Wallpaper.files).indexOf(inDir) >= 0) return inDir;
        return t.wallpaper;
    }

    // "#rgb" / "#rrggbb" / "#aarrggbb" -> "rrggbb" (for hyprctl), "" if invalid.
    function _hex6(c: string): string {
        const m = /^#?([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/i.exec(String(c || "").trim());
        if (!m) return "";
        let h = m[1].toLowerCase();
        if (h.length === 3) h = h.split("").map(x => x + x).join("");
        if (h.length === 8) h = h.slice(2); // Qt's #AARRGGBB
        return h;
    }

    // ------------------------------------------------------------------- API --

    // Apply preset `id`. withWallpaper (default true) also switches to the theme's wallpaper.
    function apply(id: string, withWallpaper: var): void {
        id = String(id || "").trim();
        if (id === "wallpaper" || id === "auto") { root.fromWallpaper(); return; }
        const t = root.find(id);
        if (!t) {
            console.warn("hyprshell: unknown theme", id, "- available:", root.themeIds.join(", "));
            return;
        }
        store.theme = t.id;
        store.mode = "preset";
        root._setColors(Object.assign({ dark: t.dark }, t.colors));
        if (withWallpaper !== false) {
            const wp = root.wallpaperFor(t);
            if (wp !== "") Wallpaper.set(wp);
        }
    }

    // Switch to "wallpaper" mode: colours follow the current wallpaper.
    function fromWallpaper(): void {
        store.mode = "wallpaper";
        if (root.wallpaperPalette) root._setColors(root.wallpaperPalette);
        // else: the quantizer result (source binding just became active) applies it.
    }

    function _step(delta: int): void {
        const n = root.themes.length;
        if (n === 0) return;
        const i = root.themeIds.indexOf(root.current);
        const next = i < 0 ? 0 : (i + delta + n) % n;
        root.apply(root.themes[next].id, true);
    }
    function next(): void { root._step(1) }
    function previous(): void { root._step(-1) }

    function reload(): void { root._scan() }

    // ------------------------------------------------------------ internals --

    property bool _firstApply: true

    function _setColors(c: var): void {
        if (!c || !c.bg) return;
        if (root._firstApply) {
            // No crossfade for the palette restored at startup.
            root._firstApply = false;
            Theme.instant = true;
            Theme.colors = c;
            Qt.callLater(() => { Theme.instant = false; });
        } else {
            Theme.colors = c;
        }
        store.colors = c;
        root._syncBorders(c);
    }

    // ---- Hyprland borders
    property double _lastBorderSync: 0
    property bool _luaNoticeShown: false

    function _syncBorders(c: var): void {
        if (!root.syncHyprBorders || !c) return;
        if (Hyprland.usingLua) {
            // Hyprland 0.55+ in Lua mode does not take `hyprctl keyword`; set the border colours
            // in hyprland.lua instead (README → "Motywy").
            if (!root._luaNoticeShown) {
                root._luaNoticeShown = true;
                console.info("hyprshell: Hyprland uses a Lua config - window border colours are not synced with the theme");
            }
            return;
        }
        const a = root._hex6(c.accent), b = root._hex6(c.accentAlt), s = root._hex6(c.surfaceHi);
        if (a === "" || b === "" || s === "") return;
        root._lastBorderSync = Date.now();
        Quickshell.execDetached(["hyprctl", "--batch",
            "keyword general:col.active_border rgba(" + a + "ff) rgba(" + b + "ff) 45deg ; "
            + "keyword general:col.inactive_border rgba(" + s + "aa)"]);
    }

    // `hyprctl reload` resets the borders to the config values – apply ours again.
    Connections {
        target: Hyprland
        function onRawEvent(event): void {
            if (event.name !== "configreloaded") return;
            if (Date.now() - root._lastBorderSync < 2000) return; // our own keyword call
            borderResync.restart();
        }
    }
    Timer {
        id: borderResync
        interval: 300
        onTriggered: root._syncBorders(Theme.colors)
    }

    // ---- Theme files
    property list<string> _files: []
    property var _parsed: ({})   // file path -> parsed theme

    function _scan(): void {
        if (scanner.running) return;
        scanner.command = ["find", "-L", root.builtinDir, root.userDir,
                           "-maxdepth", "1", "-type", "f", "-name", "*.json"];
        scanner.running = true;
    }

    Process {
        id: scanner
        stdout: StdioCollector {
            onStreamFinished: {
                const list = this.text.split("\n").filter(l => l !== "");
                list.sort();
                root._files = list;
                // Forget files that disappeared.
                const p = {};
                for (const f of list) if (root._parsed[f]) p[f] = root._parsed[f];
                root._parsed = p;
                rebuild.restart();
            }
        }
    }

    Instantiator {
        model: root._files
        delegate: FileView {
            id: themeFile
            required property string modelData
            path: modelData
            watchChanges: true
            printErrors: false
            onFileChanged: themeFile.reload()
            onLoaded: root._parseFile(themeFile.modelData, themeFile.text())
        }
    }

    function _parseFile(file: string, text: string): void {
        let obj;
        try {
            obj = JSON.parse(text);
        } catch (e) {
            console.warn("hyprshell: invalid theme file", file, "-", e);
            return;
        }
        const dir = file.slice(0, file.lastIndexOf("/"));
        const builtin = file.startsWith(root.builtinDir + "/");
        const fname = file.slice(file.lastIndexOf("/") + 1).replace(/\.json$/i, "");
        if (!obj || typeof obj !== "object" || !obj.colors || typeof obj.colors !== "object") {
            console.warn("hyprshell: theme file", file, "has no \"colors\" object");
            return;
        }
        const colors = {};
        for (const k of ["bg", "bgAlt", "surface", "surfaceHi", "fg", "fgDim", "accent", "accentAlt",
                         "good", "warn", "bad", "islandBg", "scrim"]) {
            const v = obj.colors[k];
            if (typeof v === "string" && v.trim() !== "") colors[k] = v.trim();
        }
        if (!colors.bg || !colors.fg || !colors.accent) {
            console.warn("hyprshell: theme file", file, "needs at least bg, fg and accent");
            return;
        }
        const p = Object.assign({}, root._parsed);
        p[file] = {
            id: String(obj.id || fname),
            name: String(obj.name || obj.id || fname),
            dark: obj.dark !== false,
            order: typeof obj.order === "number" ? obj.order : 1000,
            wallpaper: root.expand(String(obj.wallpaper || ""), dir),
            colors: colors,
            file: file,
            builtin: builtin
        };
        root._parsed = p;
        rebuild.restart();
    }

    Timer {
        id: rebuild
        interval: 60
        onTriggered: root._rebuild()
    }

    function _rebuild(): void {
        const byId = {};
        for (const f of root._files) {
            const t = root._parsed[f];
            if (!t) continue;
            // User themes override built-in ones with the same id.
            if (!byId[t.id] || (byId[t.id].builtin && !t.builtin)) byId[t.id] = t;
        }
        const list = Object.values(byId);
        list.sort((a, b) => a.order - b.order || a.name.localeCompare(b.name));
        root.themes = list;
        // Pick up edits of the active theme file (and apply the saved preset once themes load).
        if (root.ready && root.mode === "preset") {
            const t = root.find(root.current);
            if (t) root._setColors(Object.assign({ dark: t.dark }, t.colors));
        }
    }

    // ---- Colours from the wallpaper
    ColorQuantizer {
        id: quantizer
        source: Wallpaper.ready && (root.mode === "wallpaper" || ShellState.wallpaperPickerOpen || ShellState.settingsOpen)
            ? Wallpaper.toUrl(Wallpaper.current) : ""
        depth: 4          // 16 equal-population buckets
        rescaleSize: 96
        onColorsChanged: {
            const p = root._derive(quantizer.colors);
            if (!p) return;
            root.wallpaperPalette = p;
            if (root.mode === "wallpaper") root._setColors(p);
        }
    }

    function _clamp(x: real, a: real, b: real): real { return Math.min(b, Math.max(a, x)) }

    function _lin(v: real): real { return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4) }
    function _lum(rgb: var): real { return 0.2126 * root._lin(rgb[0]) + 0.7152 * root._lin(rgb[1]) + 0.0722 * root._lin(rgb[2]) }
    function _contrast(a: var, b: var): real {
        const la = root._lum(a), lb = root._lum(b);
        return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
    }

    // h in degrees, s/l 0..1 -> [r, g, b] 0..1
    function _hsl2rgb(h: real, s: real, l: real): var {
        h = ((h % 360) + 360) % 360 / 360;
        if (s <= 0) return [l, l, l];
        const q = l < 0.5 ? l * (1 + s) : l + s - l * s;
        const p = 2 * l - q;
        const f = t => {
            t = (t + 1) % 1;
            if (t < 1 / 6) return p + (q - p) * 6 * t;
            if (t < 1 / 2) return q;
            if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
            return p;
        };
        return [f(h + 1 / 3), f(h), f(h - 1 / 3)];
    }

    function _rgb2hsl(r: real, g: real, b: real): var {
        const mx = Math.max(r, g, b), mn = Math.min(r, g, b);
        const l = (mx + mn) / 2;
        if (mx === mn) return [0, 0, l];
        const d = mx - mn;
        const s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn);
        let h;
        if (mx === r) h = (g - b) / d + (g < b ? 6 : 0);
        else if (mx === g) h = (b - r) / d + 2;
        else h = (r - g) / d + 4;
        return [h * 60, s, l];
    }

    function _hex(rgb: var): string {
        return "#" + rgb.map(v => Math.round(root._clamp(v, 0, 1) * 255).toString(16).padStart(2, "0")).join("");
    }

    // Colour of hue h / saturation s whose lightness is moved from l until it reaches `minContrast`
    // against `bgRgb` (lighter on dark backgrounds, darker on light ones).
    function _readable(h: real, s: real, l: real, bgRgb: var, dark: bool, minContrast: real): string {
        let rgb = root._hsl2rgb(h, s, l);
        for (let i = 0; i < 40 && root._contrast(rgb, bgRgb) < minContrast; i++) {
            l = root._clamp(l + (dark ? 0.02 : -0.02), 0, 1);
            rgb = root._hsl2rgb(h, s, l);
        }
        return root._hex(rgb);
    }

    function _hueDist(a: real, b: real): real {
        const d = Math.abs(a - b) % 360;
        return d > 180 ? 360 - d : d;
    }

    function _derive(cols: var): var {
        const items = [];
        for (let i = 0; i < cols.length; i++) {
            const c = cols[i];
            const hsl = root._rgb2hsl(c.r, c.g, c.b);
            items.push({ h: hsl[0], s: hsl[1], l: hsl[2], lum: root._lum([c.r, c.g, c.b]) });
        }
        if (items.length === 0) return null;

        // Buckets hold equal pixel counts, so plain means are image-wide averages.
        const meanL = items.reduce((a, it) => a + it.l, 0) / items.length;
        const dark = meanL < 0.55;

        // Base (background) hue: saturation-weighted circular mean of the darker / lighter half.
        const sorted = items.slice().sort((a, b) => a.l - b.l);
        const half = dark ? sorted.slice(0, Math.ceil(sorted.length / 2))
                          : sorted.slice(Math.floor(sorted.length / 2));
        let x = 0, y = 0, sSum = 0;
        for (const it of half) {
            x += it.s * Math.cos(it.h * Math.PI / 180);
            y += it.s * Math.sin(it.h * Math.PI / 180);
            sSum += it.s;
        }

        // Accent: the most colourful bucket (favouring mid lightness).
        const byChroma = items.slice().sort((a, b) =>
            b.s * (1 - Math.abs(b.l - 0.55)) - a.s * (1 - Math.abs(a.l - 0.55)));
        const best = byChroma[0];
        const colourless = best.s * (1 - Math.abs(best.l - 0.55)) < 0.08;

        const baseH = sSum > 0.05 ? (Math.atan2(y, x) * 180 / Math.PI + 360) % 360 : best.h;
        const baseS = root._clamp(sSum / half.length, 0.06, dark ? 0.30 : 0.35);

        const hsl = (h, s, l) => root._hex(root._hsl2rgb(h, s, l));
        const p = { dark: dark };
        if (dark) {
            p.bg = hsl(baseH, baseS, 0.13);
            p.bgAlt = hsl(baseH, baseS, 0.10);
            p.surface = hsl(baseH, baseS, 0.20);
            p.surfaceHi = hsl(baseH, baseS, 0.28);
            p.islandBg = hsl(baseH, baseS * 0.6, 0.04);
        } else {
            p.bg = hsl(baseH, baseS, 0.95);
            p.bgAlt = hsl(baseH, baseS, 0.91);
            p.surface = hsl(baseH, baseS, 0.84);
            p.surfaceHi = hsl(baseH, baseS, 0.77);
            p.islandBg = hsl(baseH, baseS, 0.89);
        }
        const bgRgb = root._hsl2rgb(baseH, baseS, dark ? 0.13 : 0.95);
        const fgS = Math.min(baseS, 0.25);
        p.fg = root._readable(baseH, fgS, dark ? 0.88 : 0.25, bgRgb, dark, 9);
        p.fgDim = root._readable(baseH, fgS, dark ? 0.72 : 0.40, bgRgb, dark, 5);

        const aH = colourless ? (baseH + 200) % 360 : best.h;
        const aS = colourless ? 0.55 : root._clamp(best.s * 1.15, 0.55, 0.85);
        p.accent = root._readable(aH, aS, dark ? 0.72 : 0.45, bgRgb, dark, 4.5);

        // Second accent: next colourful bucket with a clearly different hue, else a hue shift.
        let altH = (aH + 45) % 360, altS = aS;
        for (const it of byChroma.slice(1)) {
            if (it.s > 0.2 && root._hueDist(it.h, aH) >= 35) {
                altH = it.h;
                altS = root._clamp(it.s * 1.15, 0.5, 0.85);
                break;
            }
        }
        p.accentAlt = root._readable(altH, altS, dark ? 0.74 : 0.47, bgRgb, dark, 4.5);

        p.good = root._readable(115, dark ? 0.50 : 0.58, dark ? 0.72 : 0.38, bgRgb, dark, 4.5);
        p.warn = root._readable(40, dark ? 0.85 : 0.80, dark ? 0.76 : 0.42, bgRgb, dark, 4.5);
        p.bad = root._readable(350, dark ? 0.80 : 0.75, dark ? 0.74 : 0.45, bgRgb, dark, 4.5);
        return p;
    }

    // ---- State file
    FileView {
        id: stateView
        path: root.stateFile
        printErrors: false
        onAdapterUpdated: stateView.writeAdapter()
        onLoaded: root._markReady()
        onLoadFailed: error => root._markReady()

        JsonAdapter {
            id: store
            property string theme: ""
            property string mode: "preset"
            property var colors: ({})
        }
    }

    function _markReady(): void {
        if (root.ready) return;
        root.ready = true;
        // Restore the cached palette right away; theme files / the quantizer refine it later.
        if (store.colors && store.colors.bg) root._setColors(store.colors);
        root._scan();
    }

    Timer {
        interval: 1500
        running: !root.ready
        onTriggered: root._markReady()
    }

    IpcHandler {
        target: "theme"

        function set(id: string): void { root.apply(id, true) }
        function next(): void { root.next() }
        function previous(): void { root.previous() }
        function list(): string { return root.themeIds.join("\n") }
        function get(): string { return root.mode === "wallpaper" ? "wallpaper" : root.current }
        function fromWallpaper(): void { root.fromWallpaper() }
        function reload(): void { root.reload() }
        function togglePicker(): void { ShellState.toggleAppearance(0) }
    }
}
