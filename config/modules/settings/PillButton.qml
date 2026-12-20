import QtQuick
import "../../common"

// Small text button (optional glyph in front).
//   variant: "tonal" (soft fill), "accent" (accent text on a soft accent fill),
//            "danger" (red text on a soft red fill)
Rectangle {
    id: root

    property string text: ""
    property int icon: 0
    property string variant: "tonal"
    signal clicked()

    readonly property color tint: root.variant === "danger" ? Theme.bad
        : root.variant === "accent" ? Theme.accent : Theme.fg

    implicitHeight: Theme.px(28)
    implicitWidth: row.implicitWidth + Theme.px(24)
    radius: height / 2
    color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b,
                   (mouse.containsMouse ? 0.06 : 0) + (root.variant === "tonal" ? (Theme.dark ? 0.08 : 0.07) : 0.14))
    border.width: root.activeFocus ? 2 : 0
    border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.5)
    opacity: root.enabled ? 1 : 0.4
    activeFocusOnTab: root.enabled
    scale: mouse.pressed ? Theme.pressScale : 1
    Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }
    Behavior on color { ColorAnimation { duration: Theme.animMs } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.px(6)
        Glyph {
            visible: root.icon > 0
            anchors.verticalCenter: parent.verticalCenter
            code: root.icon
            size: Theme.fontSize
            color: root.variant === "tonal" ? Theme.fgDim : root.tint
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.variant === "tonal" ? Theme.fg : root.tint
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
    Keys.onSpacePressed: root.clicked()
    Keys.onReturnPressed: root.clicked()
}
