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

    IpcHandler {
        target: "shell"
        function toggleLauncher(): void { root.launcherOpen = !root.launcherOpen; root.powerMenuOpen = false }
        function togglePowerMenu(): void { root.powerMenuOpen = !root.powerMenuOpen; root.launcherOpen = false }
        function toggleDnd(): void { root.dndEnabled = !root.dndEnabled }
        function closeAll(): void { root.launcherOpen = false; root.powerMenuOpen = false }
    }
}
