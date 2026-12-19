pragma Singleton
import QtQuick
import Quickshell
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
    // Hide the bar/Dynamic Island in its compact state (no exclusive zone). Peeks and the
    // expanded media card still appear. Toggle: qs -c hyprshell ipc call island toggleBar
    property bool barHidden: false
    // Tab shown by the appearance panel (modules/wallpaper/WallpaperPicker.qml): 0 = Motywy, 1 = Tapety
    property int appearanceTab: 1
    // When true the Dynamic Island shows volume/brightness changes and the classic OSD stays hidden.
    property bool osdInIsland: true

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
        function closeAll(): void { root.closeAll() }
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

    function closeAll(): void {
        root.launcherOpen = false;
        root.powerMenuOpen = false;
        root.wallpaperPickerOpen = false;
        root.cheatsheetOpen = false;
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
