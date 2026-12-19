import QtQuick
import "../../common"

// Round glyph button used inside the expanded island.
Rectangle {
    id: root

    property string icon: ""
    property int size: 32
    property int iconSize: Theme.fontSizeLarge
    property color iconColor: Theme.fg
    property bool enabledAction: true

    signal clicked()

    implicitWidth: root.size
    implicitHeight: root.size
    radius: root.size / 2
    color: mouse.containsMouse && root.enabledAction ? Theme.surface : "transparent"
    opacity: root.enabledAction ? 1 : 0.4
    Behavior on color { ColorAnimation { duration: Theme.animMs } }
    // Press feedback.
    scale: mouse.pressed && root.enabledAction ? Theme.pressScale : 1
    Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.iconColor
        font.family: Theme.fontMono
        font.pixelSize: root.iconSize
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.enabledAction ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (root.enabledAction) root.clicked()
    }
}
