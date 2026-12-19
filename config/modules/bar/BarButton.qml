import QtQuick
import "../../common"

// Small pill-shaped clickable glyph/text used throughout the bar.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property color iconColor: Theme.fg
    property bool highlighted: false

    signal clicked(var mouse)
    signal scrolled(int delta)

    implicitHeight: Theme.barHeight - Theme.gap
    implicitWidth: content.implicitWidth + Theme.padding * 2
    radius: Theme.radiusSmall
    color: highlighted ? Theme.surfaceHi
         : mouse.containsMouse ? Theme.surface : "transparent"

    Behavior on color { ColorAnimation { duration: Theme.animMs } }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: Theme.gap / 2

        Text {
            visible: root.icon !== ""
            text: root.icon
            color: root.iconColor
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeLarge
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            visible: root.label !== ""
            text: root.label
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: event => root.clicked(event)
        onWheel: event => root.scrolled(event.angleDelta.y)
    }
}
