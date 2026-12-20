import QtQuick
import "../../common"

// Square system card: a 270° ring with the value in the middle, a caption with an icon
// under it and an optional sparkline along the bottom (SysCpu, SysRam, SysDisk, SysTemp,
// SysBattery). Colour turns warn / bad near the top unless `levelColors` is off.
WidgetBase {
    id: root

    property real value: 0               // 0..1 (ring)
    property string valueText: Math.round(root.value * 100) + "%"
    property string caption: ""
    property string detail: ""
    property int icon: 0
    property var history: []
    property real historyMax: 1
    property bool showHistory: true
    property bool levelColors: true
    // Colour used when options.accent is "auto" (temperature, battery levels).
    property color autoTint: root.accentColor
    readonly property color tint: root.opt("accent", "") === "auto" ? root.autoTint
        : !root.levelColors ? root.accentColor
        : root.value >= 0.9 ? Theme.bad : root.value >= 0.75 ? Theme.warn : root.accentColor

    implicitWidth: root.u(220)
    implicitHeight: root.u(220)

    WidgetCard { anchors.fill: parent; sc: root.sc }

    Sparkline {
        visible: root.showHistory && root.history.length > 1
        x: Math.round(root.u(1))
        width: parent.width - x * 2
        height: root.u(70)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.u(1)
        values: root.history
        maxValue: root.historyMax
        color: root.tint
        fillAlpha: 0.16
        lineWidth: Math.max(1, root.u(1.5))
        opacity: 0.8
    }

    Ring {
        id: ring
        width: root.u(150)
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.u(22)
        value: root.value
        thickness: root.u(12)
        color: root.tint
    }
    Column {
        anchors.centerIn: ring
        spacing: root.u(1)
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.valueText
            color: Theme.fg
            font.family: Theme.fontMono
            font.pixelSize: root.u(36)
            font.weight: Font.DemiBold
            font.letterSpacing: -0.03 * (root.u(36))
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: text !== ""
            text: root.detail
            color: Theme.fgDim
            font.family: Theme.fontMono
            font.pixelSize: root.u(13)
        }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: ring.y + ring.height - root.u(14)
        spacing: root.u(6)
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            code: root.icon
            size: root.u(16)
            color: root.tint
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.caption
            color: Theme.fgDim
            font.family: Theme.fontMono
            font.pixelSize: root.u(13)
            font.letterSpacing: root.u(1.5)
        }
    }
}
