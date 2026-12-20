import QtQuick
import QtQuick.Shapes
import "../../common"
import "../../services"

// Desktop analog clock: a soft scalloped "cookie" (a circle with 12 gentle lobes), two thick
// rounded hands – minutes in the accent, hours in accentAlt – and a small dot that walks
// around the rim with the seconds (fixed at 12 when Settings.showSeconds is off). No numbers.
// Hands move on a spring at each minute (always forward, also across midnight).
Item {
    id: root

    property real size: Theme.px(240)
    // Seconds dot walking the rim (fixed at 12 when off), timer switch, hand colours.
    property bool seconds: Settings.showSeconds
    property bool running: true
    property color minuteColor: Theme.accent
    property color hourColor: Theme.accentAlt
    implicitWidth: root.size
    implicitHeight: root.size

    readonly property real c: root.size / 2
    readonly property int lobes: 12
    readonly property real amplitude: 0.035   // lobe depth, fraction of the radius

    // Cumulative angles (degrees), so springs never spin backwards at 12 / midnight.
    property real minuteAngle: 0
    property real hourAngle: 0
    property real secondAngle: 0
    property bool primed: false

    function step(cur: real, targetMod: real): real {
        const curMod = ((cur % 360) + 360) % 360;
        const delta = ((targetMod - curMod + 540) % 360) - 180;
        return cur + delta;
    }
    function tick(): void {
        const d = new Date();
        const m = d.getMinutes(), h = d.getHours() % 12, s = d.getSeconds();
        root.minuteAngle = root.step(root.minuteAngle, m * 6);
        root.hourAngle = root.step(root.hourAngle, h * 30 + m * 0.5);
        root.secondAngle = root.seconds ? root.step(root.secondAngle, s * 6) : root.step(root.secondAngle, 0);
        root.primed = true;
    }
    Component.onCompleted: root.tick()

    Timer {
        interval: 1000
        repeat: true
        running: root.running
        triggeredOnStart: true
        onTriggered: root.tick()
    }

    // Outline of the cookie: r(θ) = R·(1 + a·cos(12θ)), sampled finely.
    readonly property var outline: {
        const pts = [];
        const R = root.c * (1 - root.amplitude) - 1;
        const n = 240;
        for (let i = 0; i <= n; i++) {
            const t = i / n * Math.PI * 2;
            const r = R * (1 + root.amplitude * Math.cos(root.lobes * t));
            pts.push(Qt.point(root.c + r * Math.sin(t), root.c - r * Math.cos(t)));
        }
        return pts;
    }

    // Soft shadow (circle approximation; skipped when QtQuick.Effects is missing).
    Loader {
        anchors.fill: parent
        anchors.margins: root.size * 0.04
        source: Qt.resolvedUrl("../../common/GlassShadow.qml")
        onLoaded: {
            item.radius = Qt.binding(() => width / 2);
            item.blur = Qt.binding(() => root.size * 0.12);
            item.offsetY = Qt.binding(() => root.size * 0.04);
            item.color = Qt.binding(() => Qt.rgba(0, 0, 0, Theme.dark ? 0.35 : 0.18));
        }
    }

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4
        ShapePath {
            fillColor: Theme.dark ? Theme.bgAlt : Theme.surface
            strokeColor: Theme.glassEdge
            strokeWidth: 1
            PathPolyline { path: root.outline }
        }
    }

    // Seconds dot on the rim.
    Item {
        anchors.fill: parent
        rotation: root.secondAngle
        Behavior on rotation { enabled: root.primed && !Theme.reduceMotion; SpringAnimation { spring: 4; damping: 0.35; epsilon: 0.05 } }
        Rectangle {
            width: root.size * 0.045
            height: width
            radius: width / 2
            x: root.c - width / 2
            y: root.size * 0.11
            color: Theme.fg
            opacity: 0.85
        }
    }

    Item {
        anchors.fill: parent
        rotation: root.hourAngle
        Behavior on rotation { enabled: root.primed && !Theme.reduceMotion; SpringAnimation { spring: 2.6; damping: 0.28; epsilon: 0.05 } }
        Rectangle {
            readonly property real length: root.size * 0.24
            width: root.size * 0.085
            height: length + width / 2
            radius: width / 2
            x: root.c - width / 2
            y: root.c - length
            color: root.hourColor
            antialiasing: true
        }
    }
    Item {
        anchors.fill: parent
        rotation: root.minuteAngle
        Behavior on rotation { enabled: root.primed && !Theme.reduceMotion; SpringAnimation { spring: 2.6; damping: 0.28; epsilon: 0.05 } }
        Rectangle {
            readonly property real length: root.size * 0.355
            width: root.size * 0.075
            height: length + width / 2
            radius: width / 2
            x: root.c - width / 2
            y: root.c - length
            color: root.minuteColor
            antialiasing: true
        }
    }

    // Hub
    Rectangle {
        width: root.size * 0.05
        height: width
        radius: width / 2
        x: root.c - width / 2
        y: root.c - height / 2
        color: Theme.dark ? Theme.bgAlt : Theme.surface
    }
}
