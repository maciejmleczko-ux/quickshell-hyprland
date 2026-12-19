import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../../common"

// Top bar, one instance per screen (shell.qml sets `screen` and `modelData`).
PanelWindow {
    id: bar

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(screen)

    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: Theme.bg

    // ── Left ────────────────────────────────────────────────
    RowLayout {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: Theme.gap
        anchors.verticalCenter: parent.verticalCenter
        // Never run into the Dynamic Island (separate window, centred over the bar).
        width: Math.max(0, Math.min(implicitWidth, (bar.width - Theme.islandCompactMaxWidth) / 2 - Theme.gap * 2))
        spacing: Theme.gap

        BarButton {
            icon: "󰣇"
            iconColor: Theme.accent
            highlighted: ShellState.launcherOpen
            onClicked: ShellState.launcherOpen = !ShellState.launcherOpen
        }

        Workspaces {
            monitor: bar.monitor
        }

        WindowTitle {
            monitor: bar.monitor
            Layout.fillWidth: true
            Layout.maximumWidth: 400
        }
    }

    // ── Center ──────────────────────────────────────────────
    // Left empty: the Dynamic Island (modules/island) sits here and shows the clock.

    // ── Right ───────────────────────────────────────────────
    RowLayout {
        anchors.right: parent.right
        anchors.rightMargin: Theme.gap
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.gap / 2

        Tray {}
        Volume {}
        Network {}
        Battery {}

        BarButton {
            icon: ShellState.dndEnabled ? "󰂛" : "󰂚"
            iconColor: ShellState.dndEnabled ? Theme.warn : Theme.fg
            onClicked: ShellState.dndEnabled = !ShellState.dndEnabled
        }

        BarButton {
            icon: "󰐥"
            iconColor: Theme.bad
            highlighted: ShellState.powerMenuOpen
            onClicked: ShellState.powerMenuOpen = !ShellState.powerMenuOpen
        }
    }
}
