import QtQuick
import ".."
import "../../../common"

// "note": a sticky note (option "text", edited in the widget's options in the editor) in
// one of four theme tints, slightly rotated like paper.
WidgetBase {
    id: root

    readonly property color tint: {
        switch (root.opt("color", "warn")) {
        case "good": return Theme.good;
        case "accent": return Theme.accent;
        case "bad": return Theme.bad;
        default: return Theme.warn;
        }
    }
    implicitWidth: root.u(240)
    implicitHeight: Math.max(root.u(170), body.implicitHeight + root.u(56))

    Item {
        anchors.fill: parent
        rotation: -1.5
        Loader {
            anchors.fill: parent
            source: Qt.resolvedUrl("../../../common/GlassShadow.qml")
            onLoaded: {
                item.radius = Qt.binding(() => root.u(8));
                item.blur = Qt.binding(() => root.u(26));
                item.offsetY = Qt.binding(() => root.u(10));
                item.color = Qt.rgba(0, 0, 0, Theme.dark ? 0.35 : 0.15);
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: root.u(8)
            color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.94)
            // Tape
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: -root.u(10)
                width: root.u(74)
                height: root.u(22)
                rotation: 2
                color: Qt.rgba(1, 1, 1, 0.38)
            }
            Text {
                id: body
                x: root.u(20)
                y: root.u(26)
                width: parent.width - root.u(40)
                text: String(root.opt("text", ""))
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: Qt.rgba(0.1, 0.1, 0.12, 0.88)
                font.family: Theme.font
                font.pixelSize: root.u(17)
                font.weight: Font.Medium
                lineHeight: 1.15
            }
        }
    }
}
