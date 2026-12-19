import QtQuick
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import "../../common"
import "../../services"

// The island's compact state: the whole top bar in one row.
//
//   [launcher · workspaces · title]   [(spacer) clock · media]   [tray · volume · network · battery · DND · power]
//
// The clock is kept in the exact middle: both side groups get the width of the
// wider one, and the centre cluster has an invisible spacer mirroring the media
// chip. On narrow screens the window title is elided first, then hidden.
//
// `tier` (IslandWindow.tier, from the screen width) decides what is shown:
//   3 full · 2 medium (short title, no network label, long tray → overflow) · 1 compact
//   (no title, icons only, tray in an overflow popup, workspace dots) · 0 minimal (launcher, dots,
//   clock, media dot, volume icon, power).
Item {
    id: root

    required property HyprlandMonitor monitor
    // Widest this row may get (screen width minus margins).
    property real availableWidth: 100000
    // Responsive tier, see IslandWindow.tier (3 = full … 0 = minimal).
    property int tier: 3
    readonly property bool showTitle: root.tier >= 2
    readonly property bool showLabels: root.tier >= 2       // volume / battery text
    readonly property bool showNetLabel: root.tier >= 3
    // Medium tier keeps the tray inline only while it is short.
    readonly property bool fullTray: root.tier >= 3 || (root.tier === 2 && SystemTray.items.values.length <= 6)
    readonly property bool overflowTray: root.tier >= 1 && !root.fullTray
    readonly property bool dots: root.tier <= 1             // workspaces as small dots
    readonly property bool minimal: root.tier === 0
    // Pointer is over the clock/media cluster (computed by IslandWindow).
    property bool zoneHovered: false
    // Run small animations (equaliser) only while the row is shown.
    property bool live: true

    // Click on the clock/media cluster.
    signal zoneClicked()

    // Horizontal padding inside the pill and the gap between the left / centre / right groups.
    readonly property real pad: Theme.px(10)
    readonly property real groupGap: Theme.px(14)
    readonly property real titleMax: root.tier >= 3 ? Theme.px(260) : Theme.px(150)
    readonly property real sideW: Math.max(left.implicitWidth, right.implicitWidth)
    // Space the title may use before the row stops fitting in availableWidth.
    readonly property real titleBudget: (root.availableWidth - root.pad * 2 - centre.implicitWidth - root.groupGap * 2) / 2
                                        - leftFixed.implicitWidth - left.spacing

    implicitHeight: Theme.barHeight
    implicitWidth: root.pad * 2 + root.sideW * 2 + centre.implicitWidth + root.groupGap * 2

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
                dots: root.dots
            }
        }

        WindowTitle {
            anchors.verticalCenter: parent.verticalCenter
            monitor: root.monitor
            allowed: root.showTitle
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
            compact: root.minimal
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
            visible: root.fullTray
        }
        // Compact tier: the whole tray behind one button (popup).
        TrayOverflow {
            anchors.verticalCenter: parent.verticalCenter
            active: root.overflowTray
        }
        Volume {
            anchors.verticalCenter: parent.verticalCenter
            labelVisible: root.showLabels
        }
        Network {
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.minimal
            labelVisible: root.showNetLabel
        }
        Battery {
            anchors.verticalCenter: parent.verticalCenter
            shown: !root.minimal
            labelVisible: root.showLabels
        }
        BarButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.minimal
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
