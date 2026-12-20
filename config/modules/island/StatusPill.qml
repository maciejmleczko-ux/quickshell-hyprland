import QtQuick
import "../../common"

// Status pill on the right of the bar (Wi-Fi, Bluetooth, volume, battery):
// height ≈ 22, radius ≈ 7. `filled` = solid `fillColor` (accent, or fg for the battery)
// with dark text; otherwise Theme.surface with normal text. Hover brightens a little,
// press scales down like every other button.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property bool filled: true
    property color fillColor: Theme.accent
    // Text/glyph colour on the filled pill: Theme.bg is dark in dark themes and light in
    // light ones, where the accent is dark – readable both ways.
    readonly property color onFill: Theme.bg
    property color iconColor: root.filled ? root.onFill : Theme.fg
    property bool labelVisible: true
    property int labelMaxWidth: 0
    property bool interactive: true

    signal clicked(var mouse)
    signal scrolled(int delta)

    readonly property bool showLabel: root.label !== "" && root.labelVisible

    implicitHeight: Theme.px(22)
    implicitWidth: row.implicitWidth + (root.showLabel ? Theme.px(16) : Theme.px(12))
    radius: Theme.px(7)
    color: root.filled ? root.fillColor : Theme.surface
    Behavior on color { ColorAnimation { duration: Theme.animMs } }
    Behavior on implicitWidth { enabled: !Theme.reduceMotion; PanelSpring {} }
    clip: true

    scale: mouse.pressed ? Theme.pressScale : 1
    Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

    // Hover: a thin veil of fg over the fill.
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Theme.fg
        opacity: mouse.containsMouse && root.interactive ? 0.12 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.px(6)

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            text: root.icon
            color: root.iconColor
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSize
            Behavior on color { ColorAnimation { duration: Theme.animMs } }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showLabel
            width: root.labelMaxWidth > 0 ? Math.min(implicitWidth, root.labelMaxWidth) : implicitWidth
            text: root.label
            color: root.filled ? root.onFill : Theme.fg
            elide: Text.ElideRight
            maximumLineCount: 1
            textFormat: Text.PlainText
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Bold
            Behavior on color { ColorAnimation { duration: Theme.animMs } }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: event => root.clicked(event)
        onWheel: event => root.scrolled(event.angleDelta.y)
    }
}
