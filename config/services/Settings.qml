pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// User settings, persisted in ~/.config/hyprshell/settings.json ($XDG_CONFIG_HOME respected).
// The file is created with defaults on first write and watched for edits made by hand.
// Every module reads its options from here; change them in the file or via IPC `settings`.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/hyprshell"
    readonly property string path: root.dir + "/settings.json"
    property bool ready: false

    // ── Bar ──────────────────────────────────────────────────────
    // "flat"   = full-width bar, edge to edge (centre section still morphs like an island)
    // "island" = floating Dynamic Island pill holding the whole bar (default)
    property alias barStyle: adapter.barStyle
    property alias barPosition: adapter.barPosition      // "top" | "bottom"
    property alias showSeconds: adapter.showSeconds
    property alias workspaceCount: adapter.workspaceCount // persistent workspace slots shown in the bar
    // App icons next to the workspace dots (island/BarApps.qml, like Waybar's wlr/taskbar).
    property alias barApps: adapter.barApps
    property alias barAppsScope: adapter.barAppsScope    // "workspace" | "monitor" | "all"
    property alias barAppsGroup: adapter.barAppsGroup    // one icon per app (count badge) vs one per window

    // ── Weather (Open-Meteo, no API key) ─────────────────────────
    property alias weatherEnabled: adapter.weatherEnabled
    property alias weatherCity: adapter.weatherCity        // empty = detect from IP
    property alias weatherUnits: adapter.weatherUnits      // "metric" | "imperial"

    // ── Dock (off by default – the bar shows the open apps) ─────
    property alias dockEnabled: adapter.dockEnabled
    property alias dockAutoHide: adapter.dockAutoHide
    property alias dockPinned: adapter.dockPinned          // desktop entry ids, e.g. "firefox"

    // ── Desktop widgets ──────────────────────────────────────────
    property alias clockWidget: adapter.clockWidget        // { enabled, x, y } x/y = 0..1 of screen
    property alias githubWidget: adapter.githubWidget      // { enabled, x, y }
    property alias githubUser: adapter.githubUser

    // ── Sidebar tools ────────────────────────────────────────────
    property alias pomodoroWork: adapter.pomodoroWork      // minutes
    property alias pomodoroShortBreak: adapter.pomodoroShortBreak
    property alias pomodoroLongBreak: adapter.pomodoroLongBreak

    // ── Media panel ──────────────────────────────────────────────
    property alias lyricsEnabled: adapter.lyricsEnabled    // LRCLIB lookups (sends artist + title)
    property alias visualizerEnabled: adapter.visualizerEnabled // cava

    // ── Appearance (settings panel, SUPER + ,) ───────────────────
    // Theme.qml reads these; HYPRSHELL_UI_SCALE in the environment overrides uiScale.
    property alias uiScale: adapter.uiScale                // 0.75 … 1.75, every size
    property alias fontScale: adapter.fontScale            // 0.8 … 1.5, font sizes only
    property alias uiFont: adapter.uiFont                  // "" = Inter
    property alias monoFont: adapter.monoFont              // "" = JetBrainsMono Nerd Font (needs Nerd Font glyphs)
    // Hyprland window corner radius (decoration:rounding), applied by services/HyprSettings.qml
    // only while windowRoundingManaged is true (false = Hyprland's own config value is kept).
    property alias windowRounding: adapter.windowRounding  // px, 0 … 30
    property alias windowRoundingManaged: adapter.windowRoundingManaged
    property alias shellRoundingFollow: adapter.shellRoundingFollow // shell panel radii follow windowRounding
    // How the desktop changes wallpaper (modules/wallpaper/Background.qml): picker, slideshow, IPC.
    property alias wallpaperTransition: adapter.wallpaperTransition // "zoom" | "fade" | "wipe" | "none"

    // Defaults of the keys the settings panel can reset ("Przywróć domyślne").
    // Keep in sync with the JsonAdapter below.
    readonly property var defaults: ({
        barStyle: "island", barPosition: "top", showSeconds: true, workspaceCount: 6,
        barApps: true, barAppsScope: "workspace", barAppsGroup: true,
        weatherEnabled: true, weatherCity: "", weatherUnits: "metric",
        dockEnabled: false, dockAutoHide: true,
        clockWidget: { enabled: true, x: 0.72, y: 0.22 },
        githubWidget: { enabled: false, x: 0.06, y: 0.56 },
        githubUser: "",
        lyricsEnabled: true, visualizerEnabled: true,
        uiScale: 1.0, fontScale: 1.0, uiFont: "", monoFont: "",
        windowRounding: 10, windowRoundingManaged: false, shellRoundingFollow: false,
        wallpaperTransition: "zoom"
    })

    // Set `keys` back to their defaults (objects are copied, so later edits don't touch `defaults`).
    function reset(keys: var): void {
        for (const k of keys) {
            if (!(k in root.defaults)) continue;
            const v = root.defaults[k];
            adapter[k] = (v !== null && typeof v === "object") ? JSON.parse(JSON.stringify(v)) : v;
        }
    }

    function save(): void { if (root.ready) file.writeAdapter() }

    FileView {
        id: file
        path: root.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.ready = true
        onLoadFailed: error => { root.ready = true; writeAdapter() } // first run: create with defaults
        onAdapterUpdated: if (root.ready) writeAdapter()

        JsonAdapter {
            id: adapter
            property string barStyle: "island"
            property string barPosition: "top"
            property bool showSeconds: true
            property int workspaceCount: 6
            property bool barApps: true
            property string barAppsScope: "workspace"
            property bool barAppsGroup: true

            property bool weatherEnabled: true
            property string weatherCity: ""
            property string weatherUnits: "metric"

            property bool dockEnabled: false
            property bool dockAutoHide: true
            property var dockPinned: ["kitty", "firefox", "org.gnome.Nautilus", "code", "org.telegram.desktop", "obs", "vlc"]

            property var clockWidget: ({ enabled: true, x: 0.72, y: 0.22 })
            property var githubWidget: ({ enabled: false, x: 0.06, y: 0.56 })
            property string githubUser: ""

            property int pomodoroWork: 25
            property int pomodoroShortBreak: 5
            property int pomodoroLongBreak: 15

            property bool lyricsEnabled: true
            property bool visualizerEnabled: true

            property real uiScale: 1.0
            property real fontScale: 1.0
            property string uiFont: ""
            property string monoFont: ""
            property int windowRounding: 10
            property bool windowRoundingManaged: false
            property bool shellRoundingFollow: false
            property string wallpaperTransition: "zoom"
        }
    }

    IpcHandler {
        target: "settings"
        function get(key: string): string { return JSON.stringify(adapter[key]) }
        function set(key: string, json: string): void {
            try { adapter[key] = JSON.parse(json) } catch (e) { adapter[key] = json }
        }
        function path(): string { return root.path }
    }
}
