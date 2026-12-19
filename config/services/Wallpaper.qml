pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../common"

// Wallpaper manager. The shell draws the wallpaper itself (modules/wallpaper/Background.qml),
// so swww / hyprpaper / swaybg are not needed (and should not run at the same time).
//
// State is kept in ~/.local/state/hyprshell/wallpaper.json:
//   { "path": "/home/me/Pictures/Wallpapers/foo.jpg", "directory": "" }
// "directory" (optional) overrides the folder that is scanned for wallpapers.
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
        let p = root.expand(String(path || "").trim());
        if (p.startsWith("file://")) p = decodeURIComponent(p.slice(7));
        if (p === "") return;
        // Bare file names / relative paths are looked up in wallpaperDir.
        if (!p.startsWith("/")) p = root.wallpaperDir + "/" + p;
        store.path = p; // saved by onAdapterUpdated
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
            "-iregex", ".*\\.\\(jpe?g\\|png\\|webp\\|bmp\\)$"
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
                const list = this.text.split("\n").filter(l => l !== "");
                list.sort((a, b) => a.localeCompare(b));
                root.files = list;
            }
        }
        // A missing directory makes find exit with 1 and print nothing: files stays empty.
        onExited: (code, status) => {
            root.scanning = false;
            if (root._rescanQueued) {
                root._rescanQueued = false;
                root.rescan();
            }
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
        function togglePicker(): void {
            const v = !ShellState.wallpaperPickerOpen;
            ShellState.closeAll();
            ShellState.wallpaperPickerOpen = v;
        }
    }
}
