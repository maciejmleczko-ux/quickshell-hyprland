import QtQuick
import ".."
import "../desktop.js" as D
import "../../../common"
import "../../../services"

// "sys-uptime": time since boot and the load average.
WidgetBase {
    id: root

    implicitWidth: root.u(260)
    implicitHeight: root.u(110)

    readonly property bool sampling: root.live || root.preview
    onSamplingChanged: root.sampling ? SystemStats.acquire() : SystemStats.release()
    Component.onCompleted: if (root.sampling) SystemStats.acquire()
    Component.onDestruction: if (root.sampling) SystemStats.release()

    WidgetCard { anchors.fill: parent; sc: root.sc }

    Rectangle {
        id: badge
        x: root.u(18)
        anchors.verticalCenter: parent.verticalCenter
        width: root.u(54)
        height: width
        radius: root.u(16)
        color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.16)
        Glyph { anchors.centerIn: parent; code: 0xF0996; size: root.u(26); color: root.accentColor }
    }
    Column {
        anchors.left: badge.right
        anchors.leftMargin: root.u(14)
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.u(2)
        Text {
            text: "CZAS PRACY"
            color: Theme.fgDim
            font.family: Theme.fontMono
            font.pixelSize: root.u(11)
            font.letterSpacing: root.u(1.4)
        }
        Text {
            text: D.uptime(SystemStats.uptime)
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: root.u(24)
            font.weight: Font.DemiBold
        }
        Text {
            visible: SystemStats.load !== ""
            text: "load " + SystemStats.load
            color: Theme.fgDim
            font.family: Theme.fontMono
            font.pixelSize: root.u(12)
        }
    }
}
