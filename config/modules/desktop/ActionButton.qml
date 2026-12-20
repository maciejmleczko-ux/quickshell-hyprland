import QtQuick
import "../../common"

// Round / rounded-square button with a glyph (optionally a short label next to it).
//   variant: "primary" (accent fill), "tonal" (surface), "ghost" (no fill until hovered)
Item {
    id: root

    property int code: 0
    property string label: ""
    property string tip: ""
    property string variant: "tonal"
    property bool round: true
    property real size: Theme.px(48)
    property real glyphSize: root.size * 0.44
    property bool enabledState: true
    property bool checked: false
    // Tooltip below instead of above (buttons at the top edge of a surface).
    property bool tipBelow: false
    signal clicked()

    readonly property bool hovered: mouse.containsMouse
    implicitHeight: root.size
    implicitWidth: root.label === "" ? root.size : row.implicitWidth + root.size * 0.7
    opacity: root.enabledState ? 1 : 0.4

    Rectangle {
        id: bg
        anchors.fill: parent
        radius: root.round ? height / 2 : Math.round(height * 0.3)
        color: root.variant === "primary"
            ? (root.hovered ? Qt.lighter(Theme.accent, 1.08) : Theme.accent)
            : root.checked ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
            : root.variant === "ghost"
                ? (root.hovered ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08) : "transparent")
                : (root.hovered ? Theme.surfaceHi : Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.75))
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
        scale: mouse.pressed && root.enabledState ? Theme.pressScale : 1
        Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: Theme.px(6)

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                code: root.code
                size: root.glyphSize
                color: root.variant === "primary" ? Theme.bg : root.checked ? Theme.accent : Theme.fg
                Behavior on color { ColorAnimation { duration: Theme.animMs } }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.label !== ""
                text: root.label
                color: root.variant === "primary" ? Theme.bg : Theme.fg
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                font.weight: Font.Medium
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabledState
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    // Small tooltip above the button.
    Rectangle {
        visible: opacity > 0
        opacity: root.tip !== "" && root.hovered && !mouse.pressed ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
        z: 100
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.tipBelow ? parent.height + Theme.px(6) : -height - Theme.px(6)
        width: tipText.implicitWidth + Theme.px(14)
        height: tipText.implicitHeight + Theme.px(8)
        radius: Theme.radiusSmall
        color: Theme.surfaceHi
        Text {
            id: tipText
            anchors.centerIn: parent
            text: root.tip
            color: Theme.fg
            font.family: Theme.fontMono
            font.pixelSize: Theme.fontSizeSmall
        }
    }
}
