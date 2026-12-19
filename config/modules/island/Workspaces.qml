import QtQuick
import Quickshell.Hyprland
import "../../common"

// Workspaces that live on this monitor (island bar row). Click to focus, scroll to cycle.
Row {
    id: root

    required property HyprlandMonitor monitor

    // Regular (non-special) workspaces on this monitor, ordered by id.
    readonly property var workspaces: Hyprland.workspaces.values
        .filter(ws => ws.monitor === root.monitor && !ws.name.startsWith("special:"))
        .sort((a, b) => a.id - b.id)

    function cycle(step: int): void {
        const list = root.workspaces;
        if (list.length < 2) return;
        const current = list.findIndex(ws => ws.active);
        const next = (current + step + list.length) % list.length;
        list[next].activate();
    }

    spacing: Theme.gap / 2

    Repeater {
        model: root.workspaces

        Rectangle {
            id: pill
            required property HyprlandWorkspace modelData

            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: Theme.barHeight - 16
            implicitWidth: modelData.active ? implicitHeight * 2 : implicitHeight
            radius: height / 2
            color: modelData.focused ? Theme.accent
                 : modelData.active ? Theme.surfaceHi
                 : modelData.urgent ? Theme.bad
                 : wsMouse.containsMouse ? Theme.surfaceHi : Theme.surface

            Behavior on implicitWidth { NumberAnimation { duration: Theme.animMs; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Theme.animMs } }

            Text {
                anchors.centerIn: parent
                text: pill.modelData.name
                color: pill.modelData.focused ? Theme.islandBg : Theme.fg
                Behavior on color { ColorAnimation { duration: Theme.animMs } }
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                font.bold: pill.modelData.active
            }

            MouseArea {
                id: wsMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: pill.modelData.activate()
            }
        }
    }

    // Scroll anywhere over the workspace strip to switch.
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.cycle(event.angleDelta.y > 0 ? -1 : 1)
    }
}
