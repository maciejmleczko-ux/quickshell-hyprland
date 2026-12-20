import QtQuick
import QtQuick.Shapes
import ".."
import "../../../common"
import "../../../services"

// "viz-wave": the cava spectrum as a smooth symmetric wave (filled Shape, mirrored around
// the middle line, low frequencies in the centre).
WidgetBase {
    id: root

    readonly property bool card: root.opt("card", true) !== false
    implicitWidth: root.u(420)
    implicitHeight: root.u(150)

    readonly property bool listening: root.live && !root.preview
    onListeningChanged: root.listening ? Cava.acquire() : Cava.release()
    Component.onCompleted: if (root.listening) Cava.acquire()
    Component.onDestruction: if (root.listening) Cava.release()

    property real phase: 0
    NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 5000; loops: Animation.Infinite; running: (root.preview || !Cava.running) && root.live && !Theme.reduceMotion }

    // Values from the centre outwards: bass in the middle, mirrored to both sides.
    readonly property var levels: {
        const n = Cava.bars, out = [];
        for (let i = 0; i < n; i++) {
            let v = Cava.running ? (Cava.values[i] ?? 0)
                  : 0.08 + (root.preview ? 0.4 : 0.05) * (0.6 + 0.4 * Math.sin(root.phase * 2 + i * 0.5)) * (1 - i / n);
            out.push(Math.max(0.03, Math.min(1, v)));
        }
        return out;
    }
    readonly property var points: {
        const L = root.levels, n = L.length, w = area.width, h = area.height, mid = h / 2;
        const top = [], bottom = [];
        const total = n * 2 - 1;
        for (let k = 0; k < total; k++) {
            const i = Math.abs(k - (n - 1));      // centre = bass
            const x = k / (total - 1) * w;
            const amp = L[i] * mid * 0.95 * Math.pow(Math.sin(k / (total - 1) * Math.PI), 0.6);
            top.push(Qt.point(x, mid - amp));
            bottom.unshift(Qt.point(x, mid + amp));
        }
        return top.concat(bottom, [top[0]]);
    }

    WidgetCard { anchors.fill: parent; sc: root.sc; visible: root.card }

    Item {
        id: area
        anchors.fill: parent
        anchors.margins: root.card ? root.u(16) : 0
        Shape {
            anchors.fill: parent
            layer.enabled: true
            layer.samples: 4
            ShapePath {
                strokeColor: root.accentColor
                strokeWidth: Math.max(1, root.u(2))
                joinStyle: ShapePath.RoundJoin
                fillGradient: LinearGradient {
                    x1: 0; y1: 0; x2: 0; y2: area.height
                    GradientStop { position: 0; color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.05) }
                    GradientStop { position: 0.5; color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.45) }
                    GradientStop { position: 1; color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.05) }
                }
                PathPolyline { path: root.points }
            }
        }
    }
}
