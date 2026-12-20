import QtQuick
import ".."
import "../desktop.js" as D
import "../../../common"
import "../../../services"

// "sys-net": download / upload rate with two overlaid sparklines (all interfaces but lo).
WidgetBase {
    id: root

    implicitWidth: root.u(320)
    implicitHeight: root.u(150)

    readonly property bool sampling: root.live || root.preview
    onSamplingChanged: root.sampling ? SystemStats.acquire() : SystemStats.release()
    Component.onCompleted: if (root.sampling) SystemStats.acquire()
    Component.onDestruction: if (root.sampling) SystemStats.release()

    readonly property real peak: Math.max(1024, ...SystemStats.rxHistory, ...SystemStats.txHistory)

    WidgetCard { anchors.fill: parent; sc: root.sc }

    Sparkline {
        x: root.u(1); width: parent.width - root.u(2)
        anchors.bottom: parent.bottom; anchors.bottomMargin: root.u(1)
        height: root.u(80)
        values: SystemStats.rxHistory
        maxValue: root.peak
        color: root.accentColor
        fillAlpha: 0.2
        lineWidth: Math.max(1, root.u(1.8))
    }
    Sparkline {
        x: root.u(1); width: parent.width - root.u(2)
        anchors.bottom: parent.bottom; anchors.bottomMargin: root.u(1)
        height: root.u(80)
        values: SystemStats.txHistory
        maxValue: root.peak
        color: Theme.accentAlt
        fillAlpha: 0.1
        lineWidth: Math.max(1, root.u(1.5))
    }

    Row {
        x: root.u(18)
        y: root.u(14)
        spacing: root.u(22)
        Repeater {
            model: [{ code: 0xF072E, label: "POBIERANIE", v: SystemStats.rxRate, c: root.accentColor },
                    { code: 0xF0737, label: "WYSYŁANIE", v: SystemStats.txRate, c: Theme.accentAlt }]
            Column {
                required property var modelData
                spacing: root.u(1)
                Row {
                    spacing: root.u(4)
                    Glyph { code: modelData.code; size: root.u(13); color: modelData.c; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: modelData.label
                        color: Theme.fgDim
                        font.family: Theme.fontMono
                        font.pixelSize: root.u(11)
                        font.letterSpacing: root.u(1.3)
                    }
                }
                Text {
                    text: D.rate(modelData.v)
                    color: Theme.fg
                    font.family: Theme.fontMono
                    font.pixelSize: root.u(24)
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.02 * (root.u(24))
                }
            }
        }
    }
}
