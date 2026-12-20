pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Global UI state shared between modules + IPC entry points.
// From Hyprland binds:  qs -c hyprshell ipc call shell <function>
Singleton {
    id: root
    property bool launcherOpen: false
    property bool powerMenuOpen: false
    property bool dndEnabled: false
    property bool wallpaperPickerOpen: false
    property bool cheatsheetOpen: false
    // Left sidebar with tools (timer / stopwatch / pomodoro / notes); sidebarTab picks the tool.
    property bool sidebarOpen: false
    property string sidebarTab: "timer"
    // Large media panel (vinyl, equalizer, lyrics), opened from the bar's media section.
    property bool mediaPanelOpen: false
    // Hide the bar/Dynamic Island in its compact state (no exclusive zone). Peeks and the
    // expanded media card still appear. Toggle: qs -c hyprshell ipc call island toggleBar
    property bool barHidden: false
    // Settings panel ("Ustawienia", modules/settings/SettingsPanel.qml) and its section:
    // "appearance" (Wygląd) | "bar" (Pasek) | "desktop" (Pulpit) | "services" (Usługi).
    property bool settingsOpen: false
    property string settingsSection: "appearance"
    // Tab shown by the appearance panel (modules/wallpaper/WallpaperPicker.qml): 0 = Motywy, 1 = Tapety
    property int appearanceTab: 1
    // Desktop editor ("Edycja pulpitu", modules/desktop/DesktopEditor.qml): add, move and
    // configure desktop widgets on the monitor it was opened on (overlayScreen).
    // IPC: qs -c hyprshell ipc call desktop toggleEdit
    property bool desktopEditOpen: false
    // First-run welcome (modules/welcome/Welcome.qml, services/Welcome.qml).
    // `welcomeGreeting` is the short "Cześć, …!" morph of the island before the cards.
    property bool welcomeOpen: false
    property bool welcomeGreeting: false
    // When true the Dynamic Island shows volume/brightness changes and the classic OSD stays hidden.
    property bool osdInIsland: true

    // ── Which monitor overlays open on ─────────────────────
    // Screen (ShellScreen) of the focused Hyprland monitor, or null when it is unknown
    // (null = let the compositor pick, which in Hyprland is also the focused monitor).
    function focusedScreen(): var {
        const name = Hyprland.focusedMonitor?.name ?? "";
        const screens = Quickshell.screens;
        for (let i = 0; i < screens.length; i++) {
            if (screens[i].name === name) return screens[i];
        }
        return null;
    }
    // Snapshot taken whenever an overlay opens (launcher, power menu, appearance panel,
    // cheat sheet, sidebar, media panel). The overlay windows bind `screen` to it, so they open on the monitor
    // that had focus at that moment and size themselves to it (portrait side monitors
    // included), and don't jump when the pointer later moves to another monitor.
    property var overlayScreen: null
    function snapshotScreen(): void { root.overlayScreen = root.focusedScreen() }
    onLauncherOpenChanged: if (root.launcherOpen) root.snapshotScreen()
    onPowerMenuOpenChanged: if (root.powerMenuOpen) root.snapshotScreen()
    onWallpaperPickerOpenChanged: if (root.wallpaperPickerOpen) root.snapshotScreen()
    onCheatsheetOpenChanged: if (root.cheatsheetOpen) root.snapshotScreen()
    onSidebarOpenChanged: if (root.sidebarOpen) root.snapshotScreen()
    onMediaPanelOpenChanged: if (root.mediaPanelOpen) root.snapshotScreen()
    onSettingsOpenChanged: if (root.settingsOpen) root.snapshotScreen()
    onDesktopEditOpenChanged: if (root.desktopEditOpen) root.snapshotScreen()
    onWelcomeOpenChanged: if (root.welcomeOpen) root.snapshotScreen()

    // Ask the island on the focused monitor to expand/collapse the media card (IslandWindow.qml).
    signal islandToggleRequested()

    IpcHandler {
        target: "shell"
        function toggleLauncher(): void { const v = !root.launcherOpen; root.closeAll(); root.launcherOpen = v }
        function togglePowerMenu(): void { const v = !root.powerMenuOpen; root.closeAll(); root.powerMenuOpen = v }
        function toggleWallpaperPicker(): void { root.toggleAppearance(1) }
        function toggleThemePicker(): void { root.toggleAppearance(0) }
        function toggleDnd(): void { root.dndEnabled = !root.dndEnabled }
        function toggleCheatsheet(): void { const v = !root.cheatsheetOpen; root.closeAll(); root.cheatsheetOpen = v }
        function toggleSidebar(): void { const v = !root.sidebarOpen; root.closeAll(); root.sidebarOpen = v }
        function openSidebarTab(tab: string): void { root.closeAll(); root.sidebarTab = tab; root.sidebarOpen = true }
        function toggleMediaPanel(): void { const v = !root.mediaPanelOpen; root.closeAll(); root.mediaPanelOpen = v }
        function toggleSettings(): void { const v = !root.settingsOpen; root.closeAll(); root.settingsOpen = v }
        // Open the settings panel on a section: appearance | bar | desktop | services | windows | terminal
        // (Polish names work too: wyglad | pasek | pulpit | uslugi | okna).
        function openSettings(section: string): void { root.openSettings(section) }
        function closeAll(): void { root.closeAll() }
        // Replay the first-run welcome.
        function showWelcome(): void { root.showWelcome() }
        // Hard reload of the whole config (same as restarting the shell, notifications are kept).
        function reload(): void { Qt.callLater(() => Quickshell.reload(true)) }
    }

    IpcHandler {
        target: "island"
        // Expand / collapse the media card on the focused monitor (needs an MPRIS player).
        function toggle(): void { root.islandToggleRequested() }
        function toggleBar(): void { root.barHidden = !root.barHidden }
        function showBar(): void { root.barHidden = false }
        function hideBar(): void { root.barHidden = true }
    }

    IpcHandler {
        target: "desktop"
        // Desktop editor on the focused monitor (widgets, gallery, options).
        function toggleEdit(): void { root.toggleDesktopEdit() }
        function openEdit(): void { if (!root.desktopEditOpen) root.toggleDesktopEdit() }
        function closeEdit(): void { root.desktopEditOpen = false }
    }

    function toggleDesktopEdit(): void {
        const v = !root.desktopEditOpen;
        root.closeAll();
        root.desktopEditOpen = v;
    }
    function showWelcome(): void {
        root.closeAll();
        root.welcomeOpen = true;
    }

    function closeAll(): void {
        root.launcherOpen = false;
        root.powerMenuOpen = false;
        root.wallpaperPickerOpen = false;
        root.cheatsheetOpen = false;
        root.sidebarOpen = false;
        root.mediaPanelOpen = false;
        root.settingsOpen = false;
        root.desktopEditOpen = false;
    }

    readonly property var settingsSections: ["appearance", "bar", "desktop", "services", "windows", "terminal"]
    function openSettings(section: string): void {
        const alias = { wyglad: "appearance", "wygląd": "appearance", pasek: "bar",
                        pulpit: "desktop", uslugi: "services", "usługi": "services",
                        okna: "windows", opacity: "windows", przezroczystosc: "windows", "przezroczystość": "windows",
                        kitty: "terminal", prompt: "terminal" };
        const s = String(section || "").trim().toLowerCase();
        const id = alias[s] ?? s;
        if (root.settingsSections.indexOf(id) >= 0) root.settingsSection = id;
        if (!root.settingsOpen) root.closeAll();
        root.settingsOpen = true;
    }

    // Open the appearance panel on `tab`; close it if it is already showing that tab.
    function toggleAppearance(tab: int): void {
        if (root.wallpaperPickerOpen && root.appearanceTab === tab) {
            root.wallpaperPickerOpen = false;
            return;
        }
        if (!root.wallpaperPickerOpen) root.closeAll();
        root.appearanceTab = tab;
        root.wallpaperPickerOpen = true;
    }
}
