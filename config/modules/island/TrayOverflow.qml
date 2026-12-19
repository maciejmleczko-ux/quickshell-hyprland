import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "../../common"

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
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
        // Click outside (or Esc in the client under it) closes the popup.
        grabFocus: true
        color: "transparent"
        implicitWidth: box.width
        implicitHeight: box.height + box.y

        Rectangle {
            id: box
            // Small gap between the island pill and the popup.
            y: Theme.gap
            width: trayRow.implicitWidth + Theme.padding * 2
            height: trayRow.implicitHeight + Theme.padding
            radius: height / 2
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
