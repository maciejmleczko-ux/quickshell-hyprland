import QtQuick
import "../../common"

// Round glyph button (Nerd Font icon) for the media panel: hover tint, press scale,
// optional filled "primary" look (play/pause) and an "on" state for toggles (shuffle, loop).
Item {
    id: root

    property string icon: ""
    property real size: Theme.px(36)
    property real iconSize: Math.round(root.size * 0.46)
    property bool primary: false
    property bool on: false
    property string tooltip: ""
    signal clicked()

    implicitWidth: root.size
    implicitHeight: root.size
    opacity: root.enabled ? 1 : 0.35
    Behavior on opacity { NumberAnimation { duration: Theme.animMs } }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        scale: mouse.pressed ? Theme.pressScale : 1
        Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }
        color: root.primary ? Theme.accent
             : root.on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
             : mouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08)
             : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.animMs } }

        Text {
            anchors.centerIn: parent
            // Nerd Font play glyphs sit slightly left of centre.
            anchors.horizontalCenterOffset: root.primary && root.icon === "\uf04b" ? Theme.px(2) : 0
            text: root.icon
            color: root.primary ? Theme.bg : root.on ? Theme.accent : Theme.fg
            font.family: Theme.fontMono
            font.pixelSize: root.iconSize
            Behavior on color { ColorAnimation { duration: Theme.animMs } }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
