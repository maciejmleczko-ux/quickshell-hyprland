import QtQuick
import "../../common"

// Small rounded label: optional Nerd Font glyph + text ("󰓃 Głośniki", "Przez Spotify").
Rectangle {
    id: root

    property string icon: ""
    property string text: ""
    property bool interactive: false
    property real maxWidth: Theme.px(220)
    signal clicked()

    implicitHeight: Theme.px(24)
    implicitWidth: Math.min(root.maxWidth, row.implicitWidth + Theme.px(20))
    radius: height / 2
    color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, mouse.containsMouse && root.interactive ? 0.12 : 0.07)
    border.width: 1
    border.color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.06)
    scale: mouse.pressed && root.interactive ? Theme.pressScale : 1
    Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }
    Behavior on color { ColorAnimation { duration: Theme.animMs } }

    Row {
        id: row
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.width - Theme.px(20))
        spacing: Theme.px(6)

        Text {
            id: glyph
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            color: Theme.accent
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.maxWidth - Theme.px(20) - (glyph.visible ? glyph.width + row.spacing : 0))
            text: root.text
            color: Theme.fgDim
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Medium
            font.letterSpacing: Theme.tracking(Theme.fontSizeSmall)
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}
