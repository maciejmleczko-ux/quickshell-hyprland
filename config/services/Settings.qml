pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../common"
import "../modules/desktop/desktop.js" as Desk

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
    // Widget list (modules/desktop, "Edycja pulpitu"): [{ id, type, x, y, scale, screen, options }],
    // x/y = top-left corner as a fraction of the screen, screen = monitor name or null (all).
    // Absent in files from ≤ 0.3: built once from clockWidget / githubWidget (see onLoaded).
    property alias desktopWidgets: adapter.desktopWidgets
    // Clean copy of desktopWidgets (unknown types dropped, defaults filled) – read this one.
    readonly property var widgets: Array.isArray(adapter.desktopWidgets)
        ? Desk.normalize(adapter.desktopWidgets) : Desk.migrate(adapter.clockWidget, adapter.githubWidget)
    // "Dostosuj pulpit" pill shown on an empty desktop.
    property alias desktopEditButton: adapter.desktopEditButton
    // Legacy (≤ 0.3), only read for the migration above.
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
    // Window opacity / dimming (decoration:*_opacity, dim_*), same rules as the rounding: only
    // written to Hyprland while the matching *Managed flag is true (settings panel → Okna).
    property alias windowOpacityManaged: adapter.windowOpacityManaged
    property alias windowActiveOpacity: adapter.windowActiveOpacity       // 0.1 … 1
    property alias windowInactiveOpacity: adapter.windowInactiveOpacity
    property alias windowFullscreenOpacity: adapter.windowFullscreenOpacity
    property alias windowDimManaged: adapter.windowDimManaged
    property alias windowDimInactive: adapter.windowDimInactive
    property alias windowDimStrength: adapter.windowDimStrength           // 0 … 1
    // Per-app opacity window rules: [{ class, active, inactive, opaqueFullscreen }]
    property alias windowAppOpacity: adapter.windowAppOpacity

    // ── Terminal (settings panel → Terminal, services/Terminal.qml) ──
    // Nothing is written to kitty / foot / rc files until "Zastosuj" sets the *Managed flag;
    // while it is set, changes apply live.
    property alias terminalManaged: adapter.terminalManaged    // kitty include (+ foot colours)
    property alias terminalTheme: adapter.terminalTheme        // "" = follow the shell theme, else a theme id
    property alias terminalFont: adapter.terminalFont          // "" = the terminal's own font
    property alias terminalFontSize: adapter.terminalFontSize
    property alias terminalOpacity: adapter.terminalOpacity    // background_opacity 0.3 … 1
    property alias terminalPadding: adapter.terminalPadding    // window_padding_width px
    property alias terminalCursor: adapter.terminalCursor      // "block" | "beam" | "underline"
    property alias terminalCursorBlink: adapter.terminalCursorBlink
    property alias terminalTabBar: adapter.terminalTabBar      // "powerline" | "slant" | "separator" | "hidden"
    property alias promptManaged: adapter.promptManaged        // rc file sources the generated prompt
    property alias promptPreset: adapter.promptPreset          // minimal | arrow | lambda | powerline | twoline | classic
    property alias promptEngine: adapter.promptEngine          // "auto" (starship if installed) | "starship" | "shell"
    property alias promptUserHost: adapter.promptUserHost
    property alias promptGit: adapter.promptGit
    property alias promptStatus: adapter.promptStatus
    property alias promptTime: adapter.promptTime
    property alias promptPath: adapter.promptPath              // "short" (~/…) | "full" | "last"
    // How the desktop changes wallpaper (modules/wallpaper/Background.qml): picker, slideshow, IPC.
    property alias wallpaperTransition: adapter.wallpaperTransition // "zoom" | "fade" | "wipe" | "none"
    // Performance (services/Performance.qml, perf.js): "auto" = low on battery, "balanced", "low".
    property alias performanceMode: adapter.performanceMode
    // Low mode also lowers Hyprland's blur passes and turns window shadows off (HyprSettings).
    property alias hyprEcoManaged: adapter.hyprEcoManaged

    // Defaults of the keys the settings panel can reset ("Przywróć domyślne").
    // Keep in sync with the JsonAdapter below.
    readonly property var defaults: ({
        barStyle: "island", barPosition: "top", showSeconds: true, workspaceCount: 6,
        barApps: true, barAppsScope: "workspace", barAppsGroup: true,
        weatherEnabled: true, weatherCity: "", weatherUnits: "metric",
        dockEnabled: false, dockAutoHide: true,
        desktopWidgets: Desk.defaultLayout(), desktopEditButton: true,
        clockWidget: { enabled: true, x: 0.72, y: 0.22 },
        githubWidget: { enabled: false, x: 0.06, y: 0.56 },
        githubUser: "",
        lyricsEnabled: true, visualizerEnabled: true,
        uiScale: 1.0, fontScale: 1.0, uiFont: "", monoFont: "",
        windowRounding: 10, windowRoundingManaged: false, shellRoundingFollow: false,
        windowOpacityManaged: false, windowActiveOpacity: 1.0, windowInactiveOpacity: 1.0, windowFullscreenOpacity: 1.0,
        windowDimManaged: false, windowDimInactive: false, windowDimStrength: 0.3, windowAppOpacity: [],
        terminalTheme: "", terminalFont: "", terminalFontSize: 11, terminalOpacity: 1.0, terminalPadding: 8,
        terminalCursor: "beam", terminalCursorBlink: true, terminalTabBar: "powerline",
        promptPreset: "minimal", promptEngine: "auto", promptUserHost: false, promptGit: true, promptStatus: true,
        promptTime: false, promptPath: "short",
        wallpaperTransition: "zoom",
        performanceMode: "auto", hyprEcoManaged: false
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
        onLoaded: {
            root.ready = true;
            // Settings from ≤ 0.3: move the clock / GitHub switches into the widget list.
            if (!Array.isArray(adapter.desktopWidgets))
                adapter.desktopWidgets = Desk.migrate(adapter.clockWidget, adapter.githubWidget);
        }
        onLoadFailed: error => { // first run: create with defaults
            root.ready = true;
            adapter.desktopWidgets = Desk.defaultLayout();
            writeAdapter();
        }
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

            property var desktopWidgets: null
            property bool desktopEditButton: true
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
            property bool windowOpacityManaged: false
            property real windowActiveOpacity: 1.0
            property real windowInactiveOpacity: 1.0
            property real windowFullscreenOpacity: 1.0
            property bool windowDimManaged: false
            property bool windowDimInactive: false
            property real windowDimStrength: 0.3
            property var windowAppOpacity: []
            property bool terminalManaged: false
            property string terminalTheme: ""
            property string terminalFont: ""
            property real terminalFontSize: 11
            property real terminalOpacity: 1.0
            property int terminalPadding: 8
            property string terminalCursor: "beam"
            property bool terminalCursorBlink: true
            property string terminalTabBar: "powerline"
            property bool promptManaged: false
            property string promptPreset: "minimal"
            property string promptEngine: "auto"
            property bool promptUserHost: false
            property bool promptGit: true
            property bool promptStatus: true
            property bool promptTime: false
            property string promptPath: "short"
            property string wallpaperTransition: "zoom"
            property string performanceMode: "auto"
            property bool hyprEcoManaged: false
        }
    }

    IpcHandler {
        target: "settings"
        function get(key: string): string { return JSON.stringify(adapter[key]) }
        function set(key: string, json: string): void {
            try { adapter[key] = JSON.parse(json) } catch (e) { adapter[key] = json }
        }
        function path(): string { return root.path }
        // Open the settings panel on a section: appearance | bar | desktop | services | windows | terminal
        function open(section: string): void { ShellState.openSettings(section) }
    }
}
