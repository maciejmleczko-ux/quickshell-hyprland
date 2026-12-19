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
        // Never run into the centered clock.
        width: Math.min(implicitWidth, center.x - Theme.gap * 2)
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
    Clock {
        id: center
        anchors.centerIn: parent
    }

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
