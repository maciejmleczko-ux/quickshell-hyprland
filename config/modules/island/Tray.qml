import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "../../common"
import "../../services"

// StatusNotifier system tray. Left click activates, middle click secondary-activates,
// right click (or left click on menu-only items) opens the item's menu.
Row {
    id: root

    spacing: Theme.gap / 2

    Repeater {
        model: SystemTray.items

        MouseArea {
            id: trayItem
            required property SystemTrayItem modelData

            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: Theme.px(24)
            implicitHeight: implicitWidth
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            hoverEnabled: true

            onClicked: event => {
                if (event.button === Qt.MiddleButton) {
                    modelData.secondaryActivate();
                } else if (event.button === Qt.RightButton || modelData.onlyMenu) {
                    if (modelData.hasMenu) menuAnchor.open();
                } else {
                    modelData.activate();
                }
            }
            onWheel: event => modelData.scroll(event.angleDelta.y, false)

            Rectangle {
                anchors.fill: parent
                radius: Theme.px(7)
                color: trayItem.containsMouse ? Theme.surface : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.animMs } }
            }

            // image://… from the item; letter tile when the item has no usable icon
            AppIcon {
                anchors.centerIn: parent
                size: Theme.fontSizeLarge - 1
                icon: trayItem.modelData.icon
                name: trayItem.modelData.title || trayItem.modelData.id
            }

            QsMenuAnchor {
                id: menuAnchor
                menu: trayItem.modelData.menu
                anchor.item: trayItem
                // Bar at the bottom of the screen: menus open upward.
                anchor.edges: Settings.barPosition === "bottom" ? Edges.Top : Edges.Bottom
                anchor.gravity: Settings.barPosition === "bottom" ? Edges.Top : Edges.Bottom
            }
        }
    }
}
