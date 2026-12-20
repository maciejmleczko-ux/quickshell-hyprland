import QtQuick
import ".."
import "../desktop.js" as D
import "../../../common"
import "../../../services"

// "sys-overview": one card with CPU, memory, disk / and temperature bars, a CPU sparkline
// and the uptime.
WidgetBase {
    id: root

    implicitWidth: root.u(340)
    implicitHeight: col.implicitHeight + root.u(36)

    readonly property bool sampling: root.live || root.preview
    onSamplingChanged: root.sampling ? SystemStats.acquire() : SystemStats.release()
    Component.onCompleted: if (root.sampling) SystemStats.acquire()
    Component.onDestruction: if (root.sampling) SystemStats.release()

    readonly property var disk: SystemStats.disks["/"] ?? null

    function level(f: real, c: color): color { return f >= 0.9 ? Theme.bad : f >= 0.75 ? Theme.warn : c }

    WidgetCard { anchors.fill: parent; sc: root.sc }

    Column {
        id: col
        x: root.u(20)
        y: root.u(18)
        width: parent.width - root.u(40)
        spacing: root.u(10)

        Item {
            width: parent.width
            height: root.u(44)
            Column {
                spacing: 0
                Text {
                    text: "SYSTEM"
                    color: Theme.fgDim
                    font.family: Theme.fontMono
                    font.pixelSize: root.u(11)
                    font.letterSpacing: root.u(1.6)
                }
                Text {
                    text: Math.round(SystemStats.cpu * 100) + "%"
                    color: Theme.fg
                    font.family: Theme.fontMono
                    font.pixelSize: root.u(28)
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.03 * (root.u(28))
                }
            }
            Sparkline {
                anchors.right: parent.right
                width: parent.width * 0.62
                height: parent.height
                values: SystemStats.cpuHistory
                maxValue: 1
                color: root.level(SystemStats.cpu, root.accentColor)
                lineWidth: Math.max(1, root.u(1.8))
            }
        }

        Repeater {
            model: [
                { code: 0xF0EE0, label: "CPU", f: SystemStats.cpu, text: Math.round(SystemStats.cpu * 100) + "%", c: root.accentColor },
                { code: 0xF035B, label: "RAM", f: SystemStats.mem,
                  text: (SystemStats.memUsed / 1048576).toFixed(1) + " GiB", c: Theme.accentAlt },
                { code: 0xF02CA, label: "DYSK", f: root.disk ? root.disk.used / root.disk.size : 0,
                  text: root.disk ? D.bytes(root.disk.size - root.disk.used) + " wolne" : "–", c: Theme.good },
                { code: 0xF050F, label: "TEMP", f: SystemStats.hasTemp ? Math.min(1, SystemStats.temp / 100) : 0,
                  text: SystemStats.hasTemp ? Math.round(SystemStats.temp) + "°C" : "–", c: Theme.warn, hide: !SystemStats.hasTemp && !root.preview }
            ]
            Item {
                id: bar
                required property var modelData
                visible: !bar.modelData.hide
                width: col.width
                height: root.u(26)
                Glyph {
                    id: g
                    anchors.verticalCenter: parent.verticalCenter
                    code: bar.modelData.code
                    size: root.u(15)
                    color: root.level(bar.modelData.f, bar.modelData.c)
                }
                Text {
                    x: root.u(24)
                    anchors.verticalCenter: parent.verticalCenter
                    text: bar.modelData.label
                    color: Theme.fgDim
                    font.family: Theme.fontMono
                    font.pixelSize: root.u(12)
                    font.letterSpacing: root.u(1)
                }
                Rectangle {
                    x: root.u(70)
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - root.u(100)
                    height: root.u(6)
                    radius: height / 2
                    color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08)
                    Rectangle {
                        width: parent.width * Math.max(0.02, Math.min(1, bar.modelData.f))
                        height: parent.height
                        radius: parent.radius
                        color: root.level(bar.modelData.f, bar.modelData.c)
                        Behavior on width { enabled: !Theme.reduceMotion; PanelSpring {} }
                    }
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: bar.modelData.text
                    color: Theme.fg
                    font.family: Theme.fontMono
                    font.pixelSize: root.u(12)
                }
            }
        }
        Text {
            text: "czas pracy " + D.uptime(SystemStats.uptime)
            color: Theme.fgDim
            font.family: Theme.fontMono
            font.pixelSize: root.u(11)
        }
    }
}
