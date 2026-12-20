import QtQuick
import Quickshell.Widgets
import ".."
import "../../../common"
import "../../../services"

// "viz-circle": radial cava bars around the album art of the current MPRIS player; the
// cover turns slowly like a record while playing. Option "art": off = an accent disc.
WidgetBase {
    id: root

    readonly property real size: root.u(280)
    readonly property real artSize: root.size * 0.5
    readonly property int n: Cava.bars * 2      // mirrored: left and right halves

    implicitWidth: root.size
    implicitHeight: root.size

    readonly property bool listening: root.live && !root.preview
    onListeningChanged: root.listening ? Cava.acquire() : Cava.release()
    Component.onCompleted: if (root.listening) Cava.acquire()
    Component.onDestruction: if (root.listening) Cava.release()

    property real phase: 0
    NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 4000; loops: Animation.Infinite; running: (root.preview || !Cava.running) && root.live && !Theme.reduceMotion }
    function level(k: int): real {
        const half = Cava.bars;
        const i = k < half ? k : root.n - 1 - k;
        if (Cava.running) return Cava.values[i] ?? 0;
        return root.preview ? 0.25 + 0.35 * (1 - i / half) * (0.6 + 0.4 * Math.sin(root.phase + i * 0.6)) : 0.04;
    }

    // Glow
    Rectangle {
        anchors.centerIn: parent
        width: root.artSize * 1.18
        height: width
        radius: width / 2
        color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.18)
    }

    Repeater {
        model: root.n
        Item {
            required property int index
            anchors.fill: parent
            rotation: index * 360 / root.n
            Rectangle {
                readonly property real v: Math.max(0, Math.min(1, root.level(index)))
                width: Math.max(2, root.u(4.5))
                height: root.u(6) + v * (root.size / 2 - root.artSize / 2 - root.u(16))
                radius: width / 2
                x: root.size / 2 - width / 2
                y: root.size / 2 - root.artSize / 2 - root.u(8) - height
                color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.45 + 0.55 * v)
            }
        }
    }

    ClippingRectangle {
        id: art
        anchors.centerIn: parent
        width: root.artSize
        height: width
        radius: width / 2
        color: Theme.surface
        border.width: Math.max(1, root.u(2))
        border.color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.15)
        RotationAnimation on rotation {
            from: 0; to: 360; duration: 24000; loops: Animation.Infinite
            running: Media.playing && root.live && !Theme.reduceMotion
        }
        Image {
            anchors.fill: parent
            visible: root.opt("art", true) !== false && status === Image.Ready
            source: Media.artUrl
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 512
            sourceSize.height: 512
        }
        Glyph {
            anchors.centerIn: parent
            visible: root.opt("art", true) === false || Media.artUrl === ""
            code: 0xF0387
            size: root.artSize * 0.36
            color: root.accentColor
        }
        // Spindle
        Rectangle {
            anchors.centerIn: parent
            width: root.artSize * 0.09
            height: width
            radius: width / 2
            color: Theme.bgAlt
            border.width: 1
            border.color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.2)
        }
    }
}
