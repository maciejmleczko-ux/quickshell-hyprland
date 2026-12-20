import QtQuick
import ".."
import "../desktop.js" as D
import "../../../common"

// "clock-digital": big monospace HH:MM (optional seconds, 12/24 h) with the date below.
WidgetBase {
    id: root

    property var now: new Date()
    readonly property bool h24: root.opt("h24", true) !== false
    readonly property bool secs: root.opt("seconds", false) === true

    implicitWidth: Math.max(time.implicitWidth, date.implicitWidth) + root.u(20)
    implicitHeight: time.implicitHeight + (date.visible ? date.implicitHeight + root.u(2) : 0) + root.u(12)

    Timer {
        interval: 1000
        repeat: true
        running: root.live || root.preview
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Row {
        id: time
        x: root.u(10)
        y: root.u(4)
        spacing: 0
        Text {
            id: hm
            text: D.hm(root.now.getHours(), root.now.getMinutes(), root.h24)
            color: Theme.fg
            font.family: Theme.fontMono
            font.pixelSize: root.u(92)
            font.weight: Font.DemiBold
            font.letterSpacing: -0.04 * (root.u(92))
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, Theme.dark ? 0.25 : 0.06)
        }
        Text {
            visible: root.secs
            anchors.baseline: hm.baseline
            text: ":" + (root.now.getSeconds() < 10 ? "0" : "") + root.now.getSeconds()
            color: root.accentColor
            font.family: Theme.fontMono
            font.pixelSize: root.u(40)
            font.weight: Font.Medium
        }
        Text {
            visible: !root.h24
            anchors.baseline: hm.baseline
            leftPadding: root.u(8)
            text: root.now.getHours() < 12 ? "AM" : "PM"
            color: Theme.fgDim
            font.family: Theme.fontMono
            font.pixelSize: root.u(24)
        }
    }
    Text {
        id: date
        visible: root.opt("date", true) !== false
        x: root.u(14)
        anchors.top: time.bottom
        anchors.topMargin: -root.u(6)
        text: root.now.toLocaleDateString(Qt.locale("pl_PL"), "dddd, d MMMM")
        color: root.accentColor
        font.family: Theme.font
        font.pixelSize: root.u(22)
        font.weight: Font.Medium
    }
}
