import QtQuick
import Quickshell.Hyprland
import "../../common"
import "../../services"

// Bar row of the FLOATING island style (Settings.barStyle "island"): the whole bar in one
// pill.
//
//   [launcher · settings · workspaces · title]   [clock · media chip · timer · weather]   [tray … pills … DND · power]
//
// The centre group is kept in the exact middle: both side groups get the width of the
// wider one. The flat style (default) lays BarLeft / BarCentre / BarRight out directly in
// IslandWindow instead.
//
// `tier` (IslandWindow.tier, from the screen width) decides what is shown:
//   3 full · 2 medium (short title, no SSID, long tray → overflow) · 1 compact
//   (no title, icons only, tray in an overflow popup) · 0 minimal (launcher, dots, clock,
//   media dot, volume icon, power).
Item {
    id: root

    required property HyprlandMonitor monitor
    // Widest this row may get (screen width minus margins).
    property real availableWidth: 100000
    property int tier: 3
    // Pointer is over the clock / media chip (computed by IslandWindow).
    property bool zoneHovered: false
    // Run small animations (equaliser) only while the row is shown.
    property bool live: true

    signal zoneClicked()
    signal weatherClicked()

    readonly property real pad: Theme.px(10)
    readonly property real groupGap: Theme.px(14)
    readonly property real sideW: Math.max(left.implicitWidth, right.implicitWidth)

    implicitHeight: Theme.barHeight
    implicitWidth: root.pad * 2 + root.sideW * 2 + centre.implicitWidth + root.groupGap * 2

    // x in this item's coordinates → over the clock / media chip?
    function inZone(px: real): bool { return centre.inZone(px - centre.x) }

    BarLeft {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: root.pad
        anchors.verticalCenter: parent.verticalCenter
        monitor: root.monitor
        tier: root.tier
        showMedia: false
        budget: (root.availableWidth - root.pad * 2 - centre.implicitWidth - root.groupGap * 2) / 2
    }

    BarCentre {
        id: centre
        anchors.centerIn: parent
        tier: root.tier
        showMediaChip: true
        zoneHovered: root.zoneHovered
        live: root.live
        onZoneClicked: root.zoneClicked()
        onWeatherClicked: root.weatherClicked()
    }

    BarRight {
        id: right
        anchors.right: parent.right
        anchors.rightMargin: root.pad
        anchors.verticalCenter: parent.verticalCenter
        tier: root.tier
    }
}
