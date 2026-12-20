import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "../../common"
import "../../services"

// Compact-tier tray (BarRow.tier === 1, e.g. portrait monitors): one button with the
// number of tray items; click opens a small popup under it with the full tray
// (same left/middle/right-click behaviour as the normal Tray). Click outside closes it.
BarButton {
    id: root

    // Set by BarRow; the button only shows when there is something in the tray.
    property bool active: false
    readonly property int count: SystemTray.items.values.length

    visible: root.active && root.count > 0
    icon: "󰅀"
    label: root.count
    labelMono: true
    highlighted: popup.visible
    onClicked: popup.visible = !popup.visible
    // Leaving the compact tier (monitor change, uiScale) closes the popup.
    onVisibleChanged: if (!root.visible) popup.visible = false

    PopupWindow {
        id: popup

        anchor.item: root
        // Bar at the bottom: the popup opens above the button.
        readonly property bool up: Settings.barPosition === "bottom"
        anchor.edges: popup.up ? Edges.Top : Edges.Bottom
        anchor.gravity: popup.up ? Edges.Top : Edges.Bottom
        // Click outside (or Esc in the client under it) closes the popup.
        grabFocus: true
        color: "transparent"
        implicitWidth: box.width
        implicitHeight: box.height + Theme.gap

        Rectangle {
            id: box
            // Small gap between the bar and the popup.
            y: popup.up ? 0 : Theme.gap
            width: trayRow.implicitWidth + Theme.padding * 2
            height: trayRow.implicitHeight + Theme.padding
            radius: Theme.px(10)
            color: Theme.islandBg
            border.width: 1
            border.color: Theme.surface

            Tray {
                id: trayRow
                anchors.centerIn: parent
            }
        }
    }
}
