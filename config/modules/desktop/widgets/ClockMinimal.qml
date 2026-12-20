import QtQuick
import ".."
import "../../../common"

// "clock-minimal": thin analog clock without numbers – hairline hands, optional hour ticks
// and a sweeping seconds hand in the accent.
WidgetBase {
    id: root

    property var now: new Date()
    readonly property real size: root.u(200)
    readonly property real c: root.size / 2

    implicitWidth: root.size
    implicitHeight: root.size

    Timer {
        interval: 1000
        repeat: true
        running: root.live || root.preview
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    // Faint disc
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Qt.rgba(Theme.bgAlt.r, Theme.bgAlt.g, Theme.bgAlt.b, 0.35)
        border.width: Math.max(1, root.u(1.5))
        border.color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.22)
    }
    Repeater {
        model: root.opt("ticks", true) ? 12 : 0
        Item {
            required property int index
            anchors.fill: parent
            rotation: index * 30
            Rectangle {
                x: root.c - width / 2
                y: root.u(10)
                width: Math.max(1, root.u(index % 3 === 0 ? 3 : 1.5))
                height: root.u(index % 3 === 0 ? 14 : 8)
                radius: width / 2
                color: Theme.fg
                opacity: index % 3 === 0 ? 0.8 : 0.4
            }
        }
    }
    component Hand: Item {
        id: hand
        property real angle: 0
        property real length: 0
        property real thickness: 2
        property color color: Theme.fg
        anchors.fill: parent
        rotation: hand.angle
        Rectangle {
            x: root.c - width / 2
            y: root.c - hand.length
            width: hand.thickness
            height: hand.length + root.u(12)
            radius: width / 2
            color: hand.color
            antialiasing: true
        }
    }
    readonly property int hh: root.now.getHours() % 12
    readonly property int mm: root.now.getMinutes()
    readonly property int ss: root.now.getSeconds()
    Hand { angle: root.hh * 30 + root.mm * 0.5; length: root.u(52); thickness: Math.max(2, root.u(4)) }
    Hand { angle: root.mm * 6 + root.ss * 0.1; length: root.u(78); thickness: Math.max(1.5, root.u(2.5)) }
    Hand {
        visible: root.opt("seconds", true) !== false
        angle: root.ss * 6
        length: root.u(84)
        thickness: Math.max(1, root.u(1.2))
        color: root.accentColor
    }
    Rectangle {
        width: root.u(9)
        height: width
        radius: width / 2
        x: root.c - width / 2
        y: root.c - height / 2
        color: root.accentColor
        border.width: root.u(2)
        border.color: Theme.bgAlt
    }
}
