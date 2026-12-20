import QtQuick
import "../../common"

// Small clickable glyph/text used in the bar. Transparent on the bar background; a soft
// surface highlight on hover / when `highlighted`. Rounded square (radius ≈ 7) like the
// status pills next to it; monospace label (the bar is set in Theme.fontMono).
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property color iconColor: Theme.fg
    property color labelColor: Theme.fg
    property bool highlighted: false
    // 0 = no limit; otherwise the label is elided at this width.
    property int labelMaxWidth: 0
    // false = icon only (narrow screens, see BarRow.tier); the label text is kept.
    property bool labelVisible: true
    // Kept for compatibility: the bar label is always monospace now.
    property bool labelMono: true
    property int iconSize: Theme.fontSizeLarge - 1

    signal clicked(var mouse)
    signal scrolled(int delta)

    implicitHeight: Math.max(Theme.px(24), root.iconSize + Theme.px(4))
    implicitWidth: Math.max(implicitHeight, content.implicitWidth + Theme.px(12))
    radius: Theme.px(7)
    color: root.highlighted ? Theme.surfaceHi
         : mouse.containsMouse ? Theme.surface : "transparent"

    Behavior on color { ColorAnimation { duration: Theme.animMs } }
    // Press feedback.
    scale: mouse.pressed ? Theme.pressScale : 1
    Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: Theme.px(5)

        Text {
            visible: root.icon !== ""
            text: root.icon
            color: root.iconColor
            font.family: Theme.fontMono
            font.pixelSize: root.iconSize
            anchors.verticalCenter: parent.verticalCenter
            Behavior on color { ColorAnimation { duration: Theme.animMs } }
        }
        Text {
            visible: root.label !== "" && root.labelVisible
            width: root.labelMaxWidth > 0 ? Math.min(implicitWidth, root.labelMaxWidth) : implicitWidth
            text: root.label
            color: root.labelColor
            elide: Text.ElideRight
            maximumLineCount: 1
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
            Behavior on color { ColorAnimation { duration: Theme.animMs } }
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
