import QtQuick
import "../../common"

// Thick progress bar with a round knob. Drag or click to seek (when `canSeek`); while
// dragging the knob follows the pointer and `seeked(seconds)` is emitted on release.
// Keyboard seeking is handled by the panel.
Item {
    id: root

    property real position: 0   // seconds
    property real length: 0     // seconds
    property bool canSeek: false
    signal seeked(real seconds)

    readonly property bool dragging: (mouse.pressed || settle.running) && root.canSeek
    property real dragFrac: 0
    // Holds the released value until the player reports the new position.
    Timer { id: settle; interval: 700 }
    readonly property real frac: root.dragging ? root.dragFrac
        : root.length > 0 ? Math.max(0, Math.min(1, root.position / root.length)) : 0
    // Shown by the time labels while dragging.
    readonly property real displayPosition: root.dragging ? root.dragFrac * root.length : root.position

    readonly property bool hot: (mouse.containsMouse || mouse.pressed) && root.canSeek
    property real trackH: root.hot ? Theme.px(10) : Theme.px(8)
    Behavior on trackH { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.05 } }

    implicitHeight: Theme.px(22)

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.trackH
        radius: height / 2
        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.12)

        Rectangle {
            id: fill
            height: parent.height
            radius: height / 2
            width: Math.max(height, parent.width * root.frac)
            visible: root.length > 0
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Theme.accentAlt }
                GradientStop { position: 1; color: Theme.accent }
            }
            // Smooth between the 200 ms position updates (not while dragging).
            Behavior on width { enabled: !root.dragging && !Theme.reduceMotion; NumberAnimation { duration: 220; easing.type: Easing.Linear } }
        }
    }

    // Knob
    Rectangle {
        property real d: root.hot ? Theme.px(18) : Theme.px(14)
        Behavior on d { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.05 } }
        width: d
        height: d
        radius: d / 2
        visible: root.length > 0 && root.canSeek
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(root.width - width, root.width * root.frac - width / 2))
        color: Theme.fg
        border.width: Theme.px(3)
        border.color: Theme.accent
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.topMargin: -Theme.px(6)
        anchors.bottomMargin: -Theme.px(6)
        hoverEnabled: true
        enabled: root.canSeek && root.length > 0
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        preventStealing: true
        function fracAt(x: real): real { return Math.max(0, Math.min(1, x / root.width)) }
        onPressed: e => root.dragFrac = fracAt(e.x)
        onPositionChanged: e => { if (pressed) root.dragFrac = fracAt(e.x) }
        onReleased: e => {
            root.dragFrac = fracAt(e.x);
            settle.restart();
            root.seeked(root.dragFrac * root.length);
        }
    }
}
