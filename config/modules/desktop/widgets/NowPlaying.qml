import QtQuick
import Quickshell.Widgets
import ".."
import "../../../common"
import "../../../services"

// "now-playing": cover, title, artist, progress and previous / play / next of the current
// MPRIS player (services/Media.qml). Controls work on the desktop, not in the editor.
WidgetBase {
    id: root

    implicitWidth: root.u(380)
    implicitHeight: root.u(130)

    readonly property bool interactive: !root.editing && !root.preview

    WidgetCard { anchors.fill: parent; sc: root.sc }

    ClippingRectangle {
        id: art
        x: root.u(16)
        anchors.verticalCenter: parent.verticalCenter
        width: root.u(98)
        height: width
        radius: root.u(14)
        color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.18)
        Image {
            anchors.fill: parent
            source: Media.artUrl
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 256
            sourceSize.height: 256
            visible: status === Image.Ready
        }
        Glyph {
            anchors.centerIn: parent
            visible: Media.artUrl === ""
            code: 0xF0387
            size: root.u(38)
            color: root.accentColor
        }
    }

    Column {
        anchors.left: art.right
        anchors.leftMargin: root.u(16)
        anchors.right: parent.right
        anchors.rightMargin: root.u(18)
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.u(3)

        Text {
            width: parent.width
            elide: Text.ElideRight
            text: Media.hasPlayer ? Media.title : "Nic nie gra"
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: root.u(18)
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            elide: Text.ElideRight
            text: Media.hasPlayer ? (Media.artist || Media.identity) : "Włącz muzykę w dowolnym odtwarzaczu"
            color: Theme.fgDim
            font.family: Theme.font
            font.pixelSize: root.u(14)
        }
        Item { width: 1; height: root.u(4) }
        Rectangle {
            width: parent.width
            height: root.u(4)
            radius: height / 2
            color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.1)
            Rectangle {
                width: parent.width * Media.progress
                height: parent.height
                radius: parent.radius
                color: root.accentColor
            }
        }
        Row {
            spacing: root.u(10)
            topPadding: root.u(4)
            Repeater {
                model: [{ code: 0xF04AE, act: "prev" }, { code: Media.playing ? 0xF03E4 : 0xF040A, act: "play", main: true }, { code: 0xF04AD, act: "next" }]
                Rectangle {
                    id: btn
                    required property var modelData
                    width: root.u(modelData.main ? 34 : 28)
                    height: width
                    radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: modelData.main ? root.accentColor
                         : btnMouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.12) : "transparent"
                    scale: btnMouse.pressed ? Theme.pressScale : 1
                    Behavior on scale { NumberAnimation { duration: Theme.pressMs } }
                    Glyph {
                        anchors.centerIn: parent
                        code: btn.modelData.code
                        size: root.u(btn.modelData.main ? 18 : 17)
                        color: btn.modelData.main ? Theme.bg : Theme.fg
                    }
                    MouseArea {
                        id: btnMouse
                        anchors.fill: parent
                        enabled: root.interactive && Media.hasPlayer
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: btn.modelData.act === "prev" ? Media.previous() : btn.modelData.act === "next" ? Media.next() : Media.togglePlaying()
                    }
                }
            }
        }
    }
}
