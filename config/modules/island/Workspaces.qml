import QtQuick
import Quickshell.Hyprland
import "../../common"

// Workspaces that live on this monitor (island bar row). Click to focus, scroll to cycle.
//
// The active workspace is marked by one indicator pill that slides (spring on x / width)
// from the old workspace to the new one instead of jumping; the workspace pills themselves
// widen / narrow with the same spring.
Item {
    id: root

    required property HyprlandMonitor monitor
    // Narrow screens (BarRow.dots): small dots without numbers.
    property bool dots: false

    // Regular (non-special) workspaces on this monitor, ordered by id.
    readonly property var workspaces: Hyprland.workspaces.values
        .filter(ws => ws.monitor === root.monitor && !ws.name.startsWith("special:"))
        .sort((a, b) => a.id - b.id)
    readonly property int activeIndex: root.workspaces.findIndex(ws => ws.active)
    readonly property var activeWorkspace: root.activeIndex >= 0 ? root.workspaces[root.activeIndex] : null
    readonly property Item activeItem: root.activeIndex >= 0 && root.activeIndex < pills.count
        ? pills.itemAt(root.activeIndex) : null

    function cycle(step: int): void {
        const list = root.workspaces;
        if (list.length < 2) return;
        const current = list.findIndex(ws => ws.active);
        const next = (current + step + list.length) % list.length;
        list[next].activate();
    }

    readonly property int pillH: root.dots ? Math.round(Theme.barHeight * 0.28) : Theme.barHeight - Theme.px(16)

    implicitWidth: row.implicitWidth
    implicitHeight: Math.max(row.implicitHeight, root.pillH)

    // Sliding active indicator (behind the pills' labels).
    Rectangle {
        id: indicator
        visible: root.activeItem !== null
        y: Math.round((root.height - height) / 2)
        height: root.pillH
        radius: height / 2
        // Focused monitor: accent; active workspace of another monitor: a lighter surface.
        color: root.activeWorkspace?.focused ? Theme.accent : Theme.surfaceHi
        x: root.activeItem ? row.x + root.activeItem.x : 0
        width: root.activeItem ? root.activeItem.width : 0
        Behavior on x { enabled: !Theme.reduceMotion; PanelSpring {} }
        Behavior on width { enabled: !Theme.reduceMotion; PanelSpring {} }
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
    }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.dots ? Math.round(Theme.gap * 0.6) : Theme.gap / 2

        Repeater {
            id: pills
            model: root.workspaces

            Rectangle {
                id: pill
                required property HyprlandWorkspace modelData

                anchors.verticalCenter: parent.verticalCenter
                implicitHeight: root.pillH
                implicitWidth: modelData.active ? implicitHeight * (root.dots ? 2.4 : 2) : implicitHeight
                radius: height / 2
                // The active one is drawn by the sliding indicator.
                color: pill.modelData.active ? "transparent"
                     : pill.modelData.urgent ? Theme.bad
                     : wsMouse.containsMouse ? Theme.surfaceHi : Theme.surface
                scale: wsMouse.pressed ? Theme.pressScale : 1

                Behavior on implicitWidth { enabled: !Theme.reduceMotion; PanelSpring {} }
                Behavior on color { ColorAnimation { duration: Theme.animMs } }
                Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

                Text {
                    anchors.centerIn: parent
                    visible: !root.dots
                    text: pill.modelData.name
                    color: pill.modelData.focused ? Theme.islandBg : Theme.fg
                    Behavior on color { ColorAnimation { duration: Theme.animMs } }
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: pill.modelData.active ? Font.Bold : Font.Medium
                }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    // Dots are tiny: extend the click target vertically.
                    anchors.topMargin: root.dots ? -6 : 0
                    anchors.bottomMargin: root.dots ? -6 : 0
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pill.modelData.activate()
                }
            }
        }
    }

    // Scroll anywhere over the workspace strip to switch.
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.cycle(event.angleDelta.y > 0 ? -1 : 1)
    }
}
