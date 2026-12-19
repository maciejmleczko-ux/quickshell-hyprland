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
    // Tab shown by the appearance panel (modules/wallpaper/WallpaperPicker.qml): 0 = Motywy, 1 = Tapety
    property int appearanceTab: 1
    // When true the Dynamic Island shows volume/brightness changes and the classic OSD stays hidden.
    property bool osdInIsland: true

    IpcHandler {
        target: "shell"
        function toggleLauncher(): void { const v = !root.launcherOpen; root.closeAll(); root.launcherOpen = v }
        function togglePowerMenu(): void { const v = !root.powerMenuOpen; root.closeAll(); root.powerMenuOpen = v }
        function toggleWallpaperPicker(): void { root.toggleAppearance(1) }
        function toggleThemePicker(): void { root.toggleAppearance(0) }
        function toggleDnd(): void { root.dndEnabled = !root.dndEnabled }
        function closeAll(): void { root.closeAll() }
    }

    function closeAll(): void {
        root.launcherOpen = false;
        root.powerMenuOpen = false;
        root.wallpaperPickerOpen = false;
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
