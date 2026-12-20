import QtQuick
import "../../common"

// Horizontal slider: thin track, accent fill, round knob.
//   ValueSlider { from: 0.75; to: 1.75; stepSize: 0.05; value: Settings.uiScale
//                 onMoved: v => preview(v); onCommitted: v => Settings.uiScale = v }
// While dragging only `moved` fires (`liveValue` follows the pointer, `value` stays): the
// owner previews it. `committed` fires on release, on a click on the track, on the arrow
// keys / Home / End and on the wheel – store the value there. Values snap to stepSize.
Item {
    id: root

    property real from: 0
    property real to: 1
    property real stepSize: 0.05
    property real value: 0
    // Marks under the track (values), e.g. the default.
    property var ticks: []
    readonly property bool dragging: mouse.pressed
    readonly property real liveValue: root.dragging ? root._drag : root.value

    signal moved(real value)
    signal committed(real value)

    implicitWidth: Theme.px(220)
    implicitHeight: Theme.px(24)
    opacity: root.enabled ? 1 : 0.4
    activeFocusOnTab: root.enabled

    property real _drag: 0
    readonly property real knobSize: Theme.px(20)
    readonly property real span: Math.max(1, root.width - root.knobSize)
    readonly property real fraction: root.to > root.from
        ? Math.max(0, Math.min(1, (root.liveValue - root.from) / (root.to - root.from))) : 0

    function snap(v: real): real {
        const n = Math.round((v - root.from) / root.stepSize);
        const s = root.from + n * root.stepSize;
        // Kill float noise (0.30000000000000004) – 4 decimals is plenty for a slider.
        return Math.max(root.from, Math.min(root.to, Math.round(s * 10000) / 10000));
    }
    function valueAt(x: real): real {
        return root.snap(root.from + (x - root.knobSize / 2) / root.span * (root.to - root.from));
    }
    function step(n: int): void {
        root.committed(root.snap(root.value + n * root.stepSize));
    }

    // Track
    Rectangle {
        id: track
        x: root.knobSize / 2
        width: root.span
        anchors.verticalCenter: parent.verticalCenter
        height: Theme.px(4)
        radius: height / 2
        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, Theme.dark ? 0.14 : 0.16)

        Rectangle {
            width: root.fraction * parent.width
            height: parent.height
            radius: parent.radius
            color: Theme.accent
        }
    }

    // Tick marks (e.g. the default value)
    Repeater {
        model: root.ticks
        delegate: Rectangle {
            required property var modelData
            readonly property real f: (Number(modelData) - root.from) / (root.to - root.from)
            visible: f >= 0 && f <= 1
            x: root.knobSize / 2 + f * root.span - width / 2
            y: track.y + track.height + Theme.px(4)
            width: Theme.px(2)
            height: Theme.px(4)
            radius: 1
            color: Theme.fgDim
            opacity: 0.6
        }
    }

    // Knob
    Rectangle {
        id: knob
        width: root.knobSize
        height: width
        radius: width / 2
        x: root.fraction * root.span
        anchors.verticalCenter: parent.verticalCenter
        color: "#ffffff"
        border.width: root.activeFocus ? 2 : 0
        border.color: Theme.accent
        scale: mouse.pressed ? 1.08 : 1
        Behavior on scale { NumberAnimation { duration: Theme.pressMs } }
        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.topMargin: 1
            anchors.bottomMargin: -1
            radius: parent.radius
            color: Qt.rgba(0, 0, 0, 0.22)
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.topMargin: -Theme.px(6)
        anchors.bottomMargin: -Theme.px(6)
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        onPressed: event => {
            root.forceActiveFocus();
            root._drag = root.valueAt(event.x);
            root.moved(root._drag);
        }
        onPositionChanged: event => {
            if (!pressed) return;
            const v = root.valueAt(event.x);
            if (v !== root._drag) {
                root._drag = v;
                root.moved(v);
            }
        }
        onReleased: root.committed(root._drag)
        onWheel: event => {
            const d = event.angleDelta.y !== 0 ? event.angleDelta.y : -event.angleDelta.x;
            if (d !== 0) root.step(d > 0 ? 1 : -1);
        }
    }

    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Left: case Qt.Key_Down: root.step(-1); break;
        case Qt.Key_Right: case Qt.Key_Up: root.step(1); break;
        case Qt.Key_PageDown: root.step(-5); break;
        case Qt.Key_PageUp: root.step(5); break;
        case Qt.Key_Home: root.committed(root.from); break;
        case Qt.Key_End: root.committed(root.to); break;
        default: return;
        }
        event.accepted = true;
    }
}
