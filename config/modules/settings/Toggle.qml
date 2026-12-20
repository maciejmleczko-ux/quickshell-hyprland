import QtQuick
import "../../common"

// On/off switch: pill track (accent when on) with a round knob that slides on a spring.
//   Toggle { checked: Settings.dockEnabled; onToggled: v => Settings.dockEnabled = v }
// `checked` is only the displayed state – the owner sets it from its model in onToggled.
Item {
    id: root

    property bool checked: false
    signal toggled(bool value)

    implicitWidth: Theme.px(42)
    implicitHeight: Theme.px(24)
    opacity: root.enabled ? 1 : 0.4
    activeFocusOnTab: root.enabled

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, Theme.dark ? 0.16 : 0.18)
        border.width: root.activeFocus ? 2 : 0
        border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.5)
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
    }

    Rectangle {
        id: knob
        readonly property real inset: Theme.px(2)
        width: root.height - knob.inset * 2
        height: width
        radius: width / 2
        y: knob.inset
        x: root.checked ? root.width - width - knob.inset : knob.inset
        color: "#ffffff"
        scale: mouse.pressed ? 0.92 : 1
        Behavior on x { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.1 } }
        Behavior on scale { NumberAnimation { duration: Theme.pressMs } }
        // Small drop shadow under the knob.
        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.topMargin: 1
            anchors.bottomMargin: -1
            radius: parent.radius
            color: Qt.rgba(0, 0, 0, 0.18)
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.margins: -Theme.px(4)
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }

    Keys.onSpacePressed: root.toggled(!root.checked)
    Keys.onReturnPressed: root.toggled(!root.checked)
}
