import QtQuick
import Quickshell.Hyprland
import "../../common"
import "../../services"

// The island's compact state: the whole top bar in one row.
//
//   [launcher · workspaces · title]   [(spacer) clock · media]   [tray · volume · network · battery · DND · power]
//
// The clock is kept in the exact middle: both side groups get the width of the
// wider one, and the centre cluster has an invisible spacer mirroring the media
// chip. On narrow screens the window title is elided first, then hidden.
Item {
    id: root

    required property HyprlandMonitor monitor
    // Widest this row may get (screen width minus margins).
    property real availableWidth: 100000
    // Pointer is over the clock/media cluster (computed by IslandWindow).
    property bool zoneHovered: false
    // Run small animations (equaliser) only while the row is shown.
    property bool live: true

    // Click on the clock/media cluster.
    signal zoneClicked()

    readonly property real pad: 6
    readonly property real titleMax: 260
    readonly property real sideW: Math.max(left.implicitWidth, right.implicitWidth)
    // Space the title may use before the row stops fitting in availableWidth.
    readonly property real titleBudget: (root.availableWidth - root.pad * 2 - centre.implicitWidth - Theme.gap * 4) / 2
                                        - leftFixed.implicitWidth - left.spacing

    implicitHeight: Theme.barHeight
    implicitWidth: root.pad * 2 + root.sideW * 2 + centre.implicitWidth + Theme.gap * 4

    // x in this item's coordinates → is it over the clock/media cluster?
    function inZone(px: real): bool {
        return px >= centre.x - Theme.gap && px <= centre.x + centre.width + Theme.gap;
    }

    // ── Left ────────────────────────────────────────────────
    Row {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: root.pad
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.gap

        Row {
            id: leftFixed
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.gap

            BarButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "󰣇"
                iconColor: Theme.accent
                highlighted: ShellState.launcherOpen
                onClicked: ShellState.launcherOpen = !ShellState.launcherOpen
            }

            Workspaces {
                anchors.verticalCenter: parent.verticalCenter
                monitor: root.monitor
            }
        }

        WindowTitle {
            anchors.verticalCenter: parent.verticalCenter
            monitor: root.monitor
            maxWidth: Math.min(root.titleMax, root.titleBudget)
        }
    }

    // ── Centre: clock (+ media chip) ────────────────────────
    Row {
        id: centre
        anchors.centerIn: parent
        spacing: Theme.gap

        // Mirrors the media chip so the clock stays centred.
        Item {
            visible: media.visible
            width: media.implicitWidth
            height: 1
        }
        Clock {
            anchors.verticalCenter: parent.verticalCenter
            showDate: root.zoneHovered && !Media.hasPlayer
        }
        MediaMini {
            id: media
            anchors.verticalCenter: parent.verticalCenter
            animate: root.live
        }
    }

    MouseArea {
        x: centre.x - Theme.gap
        width: centre.width + Theme.gap * 2
        height: parent.height
        enabled: Media.hasPlayer
        cursorShape: Qt.PointingHandCursor
        onClicked: root.zoneClicked()
    }

    // ── Right ───────────────────────────────────────────────
    Row {
        id: right
        anchors.right: parent.right
        anchors.rightMargin: root.pad
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.gap / 2

        Tray {
            anchors.verticalCenter: parent.verticalCenter
        }
        Volume {
            anchors.verticalCenter: parent.verticalCenter
        }
        Network {
            anchors.verticalCenter: parent.verticalCenter
        }
        Battery {
            anchors.verticalCenter: parent.verticalCenter
        }
        BarButton {
            anchors.verticalCenter: parent.verticalCenter
            icon: ShellState.dndEnabled ? "󰂛" : "󰂚"
            iconColor: ShellState.dndEnabled ? Theme.warn : Theme.fg
            onClicked: ShellState.dndEnabled = !ShellState.dndEnabled
        }
        BarButton {
            anchors.verticalCenter: parent.verticalCenter
            icon: "󰐥"
            iconColor: Theme.bad
            highlighted: ShellState.powerMenuOpen
            onClicked: ShellState.powerMenuOpen = !ShellState.powerMenuOpen
        }
    }
}
