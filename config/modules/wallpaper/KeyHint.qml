import QtQuick
import "../../common"

// Keycap with a 2 px bottom skirt + label (same look as the cheat sheet).
Row {
    id: root

    property string keys: ""
    property string label: ""
    property color labelColor: Theme.fgDim

    spacing: Theme.px(6)

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(height, keyLabel.implicitWidth + Theme.px(10))
        height: keyLabel.implicitHeight + Theme.px(6)
        radius: Theme.px(5)
        color: Theme.surfaceHi
        Rectangle {
            anchors.fill: parent
            anchors.bottomMargin: 2
            radius: parent.radius
            color: Theme.surface
        }
        Text {
            id: keyLabel
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -1
            text: root.keys
            color: Theme.fg
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall
        }
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: root.labelColor
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSizeSmall
        font.letterSpacing: Theme.tracking(Theme.fontSizeSmall)
    }
}
