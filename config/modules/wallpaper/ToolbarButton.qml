import QtQuick
import "../../common"

// Round icon button of the wallpaper toolbar (Nerd Font glyph). `active` = toggled on
// (accent fill), `label` = optional short monospace text after the icon (e.g. "15m"),
// `hint` = tooltip-like caption shown under the button while hovered.
Item {
    id: root

    property string icon: ""
    property string label: ""
    property string hint: ""
    property bool active: false
    property int size: Theme.px(32)

    signal clicked()
    signal wheelStep(int step)

    implicitWidth: root.label === "" ? root.size : row.implicitWidth + Theme.px(22)
    implicitHeight: root.size

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.active ? Theme.accent
             : area.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.12)
             : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.05)
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.px(6)
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            color: root.active ? Theme.bg : Theme.fg
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSize + Theme.fontPx(1)
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.label !== ""
            text: root.label
            color: root.active ? Theme.bg : Theme.fgDim
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall
        }
    }

    scale: area.pressed ? Theme.pressScale : 1
    Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

    // Caption under the button while hovered (monospace, like the reference toolbar).
    Rectangle {
        visible: root.hint !== "" && area.containsMouse
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: Theme.px(10)
        width: hintText.implicitWidth + Theme.px(14)
        height: hintText.implicitHeight + Theme.px(8)
        radius: Theme.radiusSmall
        color: Theme.glassThick
        border.width: 1
        border.color: Theme.glassEdge
        z: 100
        Text {
            id: hintText
            anchors.centerIn: parent
            text: root.hint
            color: Theme.fg
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
        onWheel: event => {
            const d = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
            if (d !== 0) root.wheelStep(d > 0 ? 1 : -1);
        }
    }
}
