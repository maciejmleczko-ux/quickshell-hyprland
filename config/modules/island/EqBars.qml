import QtQuick
import "../../common"

// Tiny animated equaliser bars, shown while media is playing.
Row {
    id: root

    property bool playing: false
    property color color: Theme.accent
    property int barCount: 4
    property int maxHeight: 14

    spacing: 2
    implicitHeight: root.maxHeight

    Repeater {
        model: root.barCount

        Rectangle {
            id: bar
            required property int index

            anchors.bottom: parent.bottom
            width: 3
            radius: 1.5
            height: 3
            color: root.color

            // Different period per bar so they don't move in lockstep.
            readonly property int period: 380 + (bar.index * 137) % 260

            // Only while it can be seen; none in reduced motion / the low performance mode
            // (static bars then) – an endless animation repaints the bar every frame.
            SequentialAnimation on height {
                running: root.playing && root.visible && !Theme.reduceMotion
                loops: Animation.Infinite
                NumberAnimation { to: root.maxHeight; duration: bar.period; easing.type: Easing.InOutSine }
                NumberAnimation { to: root.maxHeight * 0.3; duration: bar.period * 0.8; easing.type: Easing.InOutSine }
                NumberAnimation { to: root.maxHeight * 0.7; duration: bar.period * 0.6; easing.type: Easing.InOutSine }
                NumberAnimation { to: 3; duration: bar.period * 0.7; easing.type: Easing.InOutSine }
            }

            // Reduced motion: still bars of different heights, so "playing" stays readable.
            Binding on height {
                when: root.playing && Theme.reduceMotion
                value: root.maxHeight * [0.6, 1, 0.45, 0.8][bar.index % 4]
            }

            // Settle back down when playback stops.
            Connections {
                target: root
                function onPlayingChanged() { if (!root.playing) bar.height = 3 }
            }
        }
    }
}
