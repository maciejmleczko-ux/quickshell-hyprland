import QtQuick
import ".."
import "../../../common"

// "clock-cookie": the scalloped analog clock (AnalogClock.qml).
WidgetBase {
    id: root
    implicitWidth: root.u(240)
    implicitHeight: root.u(240)

    AnalogClock {
        anchors.fill: parent
        size: root.u(240)
        running: root.live || root.preview
        seconds: root.opt("seconds", true)
        minuteColor: root.accentColor
        hourColor: root.opt("accent", "accent") === "alt" ? Theme.accent : Theme.accentAlt
    }
}
