pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../common"
import "../modules/wallpaper/hue.js" as Hue

// Wallpaper manager. The shell draws the wallpaper itself (modules/wallpaper/Background.qml),
// so swww / hyprpaper / swaybg are not needed (and should not run at the same time).
//
// State is kept in ~/.local/state/hyprshell/wallpaper.json:
//   { "path": "/home/me/Pictures/Wallpapers/foo.jpg", "directory": "",
//     "recent": [ … last 12 applied, newest first … ],
//     "slideshow": false, "slideshowInterval": 15, "slideshowFilter": "" }
// "directory" (optional) overrides the folder that is scanned for wallpapers. Older files
// with only "path" / "directory" keep working (the other keys get their defaults).
//
// Colour filter: the dominant colour of every wallpaper (one of modules/wallpaper/hue.js
// BUCKETS) is computed once with Quickshell's ColorQuantizer, one file at a time in the
// background, and cached in ~/.cache/hyprshell/wallpaper-colors.json keyed by path + mtime.
// The analysis starts the first time it is needed (picker opened, filtered slideshow).
//
// Slideshow: changes the wallpaper every `slideshowInterval` minutes, also with the picker
// closed; with `slideshowFilter` set (a bucket id) it only picks wallpapers of that colour.
//
// From the terminal / Hyprland binds:  qs -c hyprshell ipc call wallpaper <function>
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (root.home + "/.local/state")
    readonly property string stateFile: root.stateHome + "/hyprshell/wallpaper.json"

    // Folder scanned for wallpapers. Change the default here or set "directory" in the state file.
    property string defaultDir: root.home + "/Pictures/Wallpapers"
    readonly property string wallpaperDir: (root.expand(store.directory) || root.defaultDir).replace(/(.)\/+$/, "$1")

    // Built-in fallback, used when nothing is set or the saved file is missing/broken.
    readonly property string defaultWallpaper: Quickshell.shellPath("assets/wallpapers/hyprshell-aurora.jpg")

    // Absolute path of the current wallpaper (never empty).
    readonly property string current: store.path !== "" ? store.path : root.defaultWallpaper

    // True once the state file was read (or found missing) – avoids flashing the default at startup.
    property bool ready: false

    // Sorted absolute paths of the images found in wallpaperDir.
    property list<string> files: []
    property bool scanning: false

    // Last applied wallpapers, newest first (max 12).
    readonly property var recent: {
        const r = store.recent;
        return r && r.length !== undefined ? Array.from(r).map(String) : [];
    }
    readonly property int recentMax: 12

    // Slideshow (persisted in the state file).
    readonly property bool slideshow: store.slideshow
    readonly property int slideshowInterval: Math.max(1, store.slideshowInterval || 15) // minutes
    readonly property string slideshowFilter: store.slideshowFilter

    // Colour buckets: bump of hueRevision = new results (bind to it, then call hueOf()).
    property int hueRevision: 0
    readonly property int hueTotal: root.files.length
    property int hueKnown: 0
    readonly property bool hueAnalyzing: root._hueBusy

    // --------------------------------------------------------------- helpers --

    // "~/x" -> "/home/me/x"
    function expand(p: string): string {
        if (!p) return "";
        if (p === "~") return root.home;
        if (p.startsWith("~/")) return root.home + p.slice(1);
        return p;
    }

    // Absolute path -> file:// URL, escaping characters such as '#', '?' and spaces.
    function toUrl(p: string): string {
        if (!p) return "";
        if (p.startsWith("file:") || p.startsWith("qrc:")) return p;
        return "file://" + p.split("/").map(s => encodeURIComponent(s)).join("/");
    }

    function fileName(p: string): string {
        return p.slice(p.lastIndexOf("/") + 1);
    }

    // Shorten a path for display: /home/me/x -> ~/x
    function prettyPath(p: string): string {
        if (root.home !== "" && (p === root.home || p.startsWith(root.home + "/")))
            return "~" + p.slice(root.home.length);
        return p;
    }

    // ------------------------------------------------------------------- API --

    function set(path: string): void {
        root._apply(path, false);
    }

    // Like set(), but remembers where on which monitor the change came from (nx / ny = 0…1 of
    // the screen, e.g. the centre of the applied card in the picker): Background.qml starts its
    // "wipe" transition there, so the new wallpaper grows out of the card.
    function setFrom(path: string, screenName: string, nx: real, ny: real): void {
        root._origin = { screen: screenName, x: Math.max(0, Math.min(1, nx)), y: Math.max(0, Math.min(1, ny)), at: Date.now() };
        root._apply(path, false);
    }

    // Origin of the latest change for monitor `screenName`, or null (other monitor, too old,
    // or a change without one: slideshow, IPC, keybinds – those start from the centre).
    function originFor(screenName: string): var {
        const o = root._origin;
        if (!o || o.screen !== screenName || Date.now() - o.at > 3000) return null;
        return o;
    }
    property var _origin: null

    function _apply(path: string, viaSlideshow: bool): void {
        let p = root.expand(String(path || "").trim());
        if (p.startsWith("file://")) p = decodeURIComponent(p.slice(7));
        if (p === "") return;
        // Bare file names / relative paths are looked up in wallpaperDir.
        if (!p.startsWith("/")) p = root.wallpaperDir + "/" + p;
        const rec = [p].concat(root.recent.filter(r => r !== p)).slice(0, root.recentMax);
        store.recent = rec;
        store.path = p; // saved by onAdapterUpdated
        // A wallpaper picked by hand starts a fresh slideshow interval.
        if (!viaSlideshow && slideTimer.running) slideTimer.restart();
    }

    // ------------------------------------------------------------- slideshow --

    // on = start / stop. `filter` (bucket id or "") = only wallpapers of that colour.
    function setSlideshow(on: bool, filter: string): void {
        store.slideshowFilter = filter && Hue.find(filter) ? filter : "";
        if (on && store.slideshowFilter !== "") root.ensureColors();
        store.slideshow = on;
    }
    function toggleSlideshow(filter: string): void { root.setSlideshow(!store.slideshow, filter) }
    function setSlideshowInterval(minutes: int): void {
        store.slideshowInterval = Math.max(1, Math.min(24 * 60, minutes));
        if (slideTimer.running) slideTimer.restart();
    }

    // Wallpapers of bucket `id` ("" = all), in folder order.
    function filesWithHue(id: string): var {
        const all = Array.from(root.files);
        if (!id) return all;
        return all.filter(p => root.hueOf(p) === id);
    }

    function _slideshowStep(): void {
        let pool = root.filesWithHue(store.slideshowFilter);
        if (pool.length === 0) pool = Array.from(root.files);
        pool = pool.filter(p => p !== root.current);
        if (pool.length === 0) return;
        root._apply(pool[Math.floor(Math.random() * pool.length)], true);
    }

    Timer {
        id: slideTimer
        interval: root.slideshowInterval * 60000
        running: root.ready && store.slideshow && root.files.length > 1
        repeat: true
        onTriggered: root._slideshowStep()
    }

    // --------------------------------------------------------- colour buckets --

    // Bucket id of a wallpaper ("" = not analysed yet / unreadable). Bind to hueRevision.
    function hueOf(path: string): string {
        const e = root._hues[path];
        if (!e || e.m !== root._mtimes[path] || e.h === "?") return "";
        return e.h;
    }
    function hueName(id: string): string { return Hue.nameOf(id) }

    // Start (or continue) analysing the wallpapers that are not in the cache yet.
    function ensureColors(): void {
        root._huesWanted = true;
        root._queueHues();
    }

    readonly property string cacheHome: Quickshell.env("XDG_CACHE_HOME") || (root.home + "/.cache")
    readonly property string colorCacheFile: root.cacheHome + "/hyprshell/wallpaper-colors.json"
    property var _hues: ({})       // path -> { m: mtime, h: bucket id or "?" }
    property var _mtimes: ({})     // path -> mtime string from the last scan
    property bool _cacheLoaded: false
    property bool _huesWanted: false
    property bool _hueBusy: false
    property var _hueQueue: []
    property string _huePath: ""

    function _countKnown(): void {
        let n = 0;
        const fl = root.files;
        for (let i = 0; i < fl.length; i++) if (root.hueOf(fl[i]) !== "") n++;
        root.hueKnown = n;
    }

    function _queueHues(): void {
        if (!root._huesWanted || !root._cacheLoaded || root.scanning) return;
        const fl = Array.from(root.files);
        root._hueQueue = fl.filter(p => { const e = root._hues[p]; return !e || e.m !== root._mtimes[p]; });
        root._countKnown();
        if (!root._hueBusy) root._hueNext();
    }

    function _hueNext(): void {
        while (root._hueQueue.length > 0) {
            const p = root._hueQueue.shift();
            const e = root._hues[p];
            if (e && e.m === root._mtimes[p]) continue;
            root._huePath = p;
            root._hueBusy = true;
            quantizer.source = "";               // same URL twice would not restart
            quantizer.source = root.toUrl(p);
            hueWatchdog.restart();
            return;
        }
        root._hueBusy = false;
    }

    function _hueResult(colors: var): void {
        hueWatchdog.stop();
        // ColorQuantizer can emit colorsChanged twice for one result (bindable + explicit).
        const p = root._huePath;
        if (p === "") return;
        root._huePath = "";
        const h = Hue.classify(colors);
        root._hues[p] = { m: root._mtimes[p] ?? "", h: h === "" ? "?" : h };
        if (h !== "") root.hueKnown++;
        hueFlush.restart();
        cacheSave.restart();
        // Yield a frame between files (each decode runs on a worker thread).
        hueGap.restart();
    }

    // One file at a time, so a large folder never floods the thread pool.
    ColorQuantizer {
        id: quantizer
        depth: 3            // 8 equal-population colours are enough for a dominant hue
        rescaleSize: 64
        onColorsChanged: root._hueResult(quantizer.colors)
    }

    Timer { id: hueGap; interval: 40; onTriggered: root._hueNext() }
    // Results reach bindings in batches (a filter re-evaluates the whole list).
    Timer { id: hueFlush; interval: 350; onTriggered: root.hueRevision++ }
    // A decode that never reports back (should not happen: ColorQuantizer also reports
    // unreadable files) – mark the file unreadable after 20 s and go on.
    Timer {
        id: hueWatchdog
        interval: 20000
        onTriggered: root._hueResult([])
    }

    FileView {
        id: cacheView
        path: root.colorCacheFile
        printErrors: false
        onLoaded: {
            try {
                const j = JSON.parse(cacheView.text());
                if (j && j.entries && typeof j.entries === "object") root._hues = j.entries;
            } catch (e) {}
            root._cacheLoaded = true;
            root.hueRevision++;
            root._queueHues();
        }
        onLoadFailed: error => { root._cacheLoaded = true; root._queueHues(); }
    }

    Timer {
        id: cacheSave
        interval: 2000
        onTriggered: cacheView.setText(JSON.stringify({ version: 1, entries: root._hues }))
    }

    function _step(delta: int): void {
        const n = root.files.length;
        if (n === 0) return;
        const i = root.files.indexOf(root.current);
        const next = i < 0 ? (delta > 0 ? 0 : n - 1) : (i + delta + n) % n;
        root.set(root.files[next]);
    }

    function next(): void { root._step(1) }
    function previous(): void { root._step(-1) }

    function random(): void {
        const n = root.files.length;
        if (n === 0) return;
        if (n === 1) { root.set(root.files[0]); return; }
        let p = root.current;
        while (p === root.current) p = root.files[Math.floor(Math.random() * n)];
        root.set(p);
    }

    function rescan(): void {
        if (scanner.running) {
            root._rescanQueued = true;
            return;
        }
        root.scanning = true;
        scanner.command = [
            "find", "-L", root.wallpaperDir, "-maxdepth", "3", "-type", "f",
            "-iregex", ".*\\.\\(jpe?g\\|png\\|webp\\|bmp\\)$",
            "-printf", "%T@\\t%p\\n"
        ];
        scanner.running = true;
    }

    property bool _rescanQueued: false

    onWallpaperDirChanged: if (root.ready) root.rescan()

    // ------------------------------------------------------------ internals --

    Process {
        id: scanner
        stdout: StdioCollector {
            onStreamFinished: {
                // "<mtime>\t<path>" per line (mtime = cache key of the colour analysis).
                const mt = {};
                const list = [];
                for (const line of this.text.split("\n")) {
                    const tab = line.indexOf("\t");
                    if (tab <= 0) continue;
                    const p = line.slice(tab + 1);
                    mt[p] = line.slice(0, tab);
                    list.push(p);
                }
                list.sort((a, b) => a.localeCompare(b));
                root._mtimes = mt;
                root.files = list;
            }
        }
        // A missing directory makes find exit with 1 and print nothing: files stays empty.
        onExited: (code, status) => {
            root.scanning = false;
            if (root._rescanQueued) {
                root._rescanQueued = false;
                root.rescan();
                return;
            }
            root._queueHues();
        }
    }

    // FileView creates the parent directory (~/.local/state/hyprshell) itself on first write.
    FileView {
        id: stateView
        path: root.stateFile
        printErrors: false
        onAdapterUpdated: stateView.writeAdapter()
        onLoaded: root._markReady()
        onLoadFailed: error => root._markReady()

        JsonAdapter {
            id: store
            property string path: ""
            property string directory: ""
            property var recent: []
            property bool slideshow: false
            property int slideshowInterval: 15
            property string slideshowFilter: ""
        }
    }

    function _markReady(): void {
        if (root.ready) return;
        root.ready = true;
        root.rescan();
    }

    // Safety net in case neither loaded() nor loadFailed() is delivered.
    Timer {
        interval: 1500
        running: !root.ready
        onTriggered: root._markReady()
    }

    IpcHandler {
        target: "wallpaper"

        function set(path: string): void { root.set(path) }
        function next(): void { root.next() }
        function previous(): void { root.previous() }
        function random(): void { root.random() }
        function rescan(): void { root.rescan() }
        function get(): string { return root.current }
        function togglePicker(): void { ShellState.toggleAppearance(1) }
        // Slideshow: every N minutes a random wallpaper (of the saved colour filter, if any).
        function slideshow(on: bool): void { root.setSlideshow(on, store.slideshowFilter) }
        function toggleSlideshow(): void { root.toggleSlideshow(store.slideshowFilter) }
        function setSlideshowInterval(minutes: int): void { root.setSlideshowInterval(minutes) }
        // Colour filter of the slideshow: red orange yellow green blue purple pink grey, "" = all.
        function setSlideshowFilter(color: string): void { root.setSlideshow(store.slideshow, color) }
        function recent(): string { return root.recent.join("\n") }
        // Dominant colour (bucket id) of a wallpaper; "" while not analysed.
        function colorOf(path: string): string { root.ensureColors(); return root.hueOf(root.expand(path)) }
    }
}
