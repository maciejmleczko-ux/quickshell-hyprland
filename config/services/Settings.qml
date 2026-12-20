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

    // ── Weather (Open-Meteo, no API key) ─────────────────────────
    property alias weatherEnabled: adapter.weatherEnabled
    property alias weatherCity: adapter.weatherCity        // empty = detect from IP
    property alias weatherUnits: adapter.weatherUnits      // "metric" | "imperial"

    // ── Dock ─────────────────────────────────────────────────────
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

            property bool weatherEnabled: true
            property string weatherCity: ""
            property string weatherUnits: "metric"

            property bool dockEnabled: true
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
