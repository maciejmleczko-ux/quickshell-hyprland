import QtQuick
import "../../common"

// Small clickable glyph/text used in the island's bar row. Transparent on the
// black pill; a soft surface highlight on hover / when `highlighted`.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property color iconColor: Theme.fg
    property bool highlighted: false
    // 0 = no limit; otherwise the label is elided at this width.
    property int labelMaxWidth: 0
    // false = icon only (narrow screens, see BarRow.tier); the label text is kept.
    property bool labelVisible: true
    // Monospaced label (tabular figures) for values that change in place: "45%".
    property bool labelMono: false

    signal clicked(var mouse)
    signal scrolled(int delta)

    implicitHeight: Theme.barHeight - 10
    implicitWidth: content.implicitWidth + Theme.padding * 1.4
    radius: height / 2
    color: root.highlighted ? Theme.surfaceHi
         : mouse.containsMouse ? Theme.surface : "transparent"

    Behavior on color { ColorAnimation { duration: Theme.animMs } }
    // Press feedback.
    scale: mouse.pressed ? Theme.pressScale : 1
    Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: Theme.gap / 2

        Text {
            visible: root.icon !== ""
            text: root.icon
            color: root.iconColor
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeLarge - 1
            anchors.verticalCenter: parent.verticalCenter
            Behavior on color { ColorAnimation { duration: Theme.animMs } }
        }
        Text {
            visible: root.label !== "" && root.labelVisible
            width: root.labelMaxWidth > 0 ? Math.min(implicitWidth, root.labelMaxWidth) : implicitWidth
            text: root.label
            color: Theme.fg
            elide: Text.ElideRight
            maximumLineCount: 1
            font.family: root.labelMono ? Theme.fontMono : Theme.font
            font.pixelSize: Theme.fontSizeSmall + 1
            font.weight: Font.Medium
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
