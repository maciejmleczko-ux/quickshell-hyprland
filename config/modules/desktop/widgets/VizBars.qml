import QtQuick
import ".."
import "../../../common"
import "../../../services"

// "viz-bars": cava spectrum as rounded bars (services/Cava.qml – one shared process, runs
// only while a visualizer is visible and something plays). Option "mirrored": bars grow up
// and down from the middle line. Idle: a row of dots.
WidgetBase {
    id: root

    readonly property bool mirrored: root.opt("mirrored", false) === true
    readonly property bool card: root.opt("card", true) !== false
    readonly property int count: Cava.bars

    implicitWidth: root.u(420)
    implicitHeight: root.u(150)

    readonly property bool listening: root.live && !root.preview
    onListeningChanged: root.listening ? Cava.acquire() : Cava.release()
    Component.onCompleted: if (root.listening) Cava.acquire()
    Component.onDestruction: if (root.listening) Cava.release()

    // Gallery / no cava: a gentle fake spectrum so the widget never looks empty.
    property real phase: 0
    NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 4000; loops: Animation.Infinite; running: (root.preview || !Cava.running) && root.live && !Theme.reduceMotion }
    function level(i: int): real {
        if (Cava.running) return Cava.values[i] ?? 0;
        if (!root.preview) return 0;
        const x = i / root.count;
        return 0.18 + 0.5 * Math.pow(Math.sin(x * Math.PI), 1.4) * (0.6 + 0.4 * Math.sin(root.phase + i * 0.7));
    }

    WidgetCard { anchors.fill: parent; sc: root.sc; visible: root.card }

    Item {
        id: area
        anchors.fill: parent
        anchors.margins: root.card ? root.u(18) : 0
        readonly property real slot: width / root.count
        readonly property real barW: Math.max(2, slot * 0.62)

        Repeater {
            model: root.count
            Rectangle {
                required property int index
                readonly property real v: Math.max(0, Math.min(1, root.level(index)))
                readonly property real h: Math.max(area.barW, area.height * v)
                x: index * area.slot + (area.slot - width) / 2
                width: area.barW
                height: h
                y: root.mirrored ? (area.height - h) / 2 : area.height - h
                radius: width / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.lighter(root.accentColor, 1.15) }
                    GradientStop { position: 1; color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.55) }
                }
            }
        }
    }
}
