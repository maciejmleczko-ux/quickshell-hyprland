import QtQuick
import ".."
import "../../../common"
import "../../../services"

// "sys-temp": CPU temperature (hwmon / thermal_zone). Without a sensor the widget hides
// itself on the desktop and shows "brak czujnika" in the editor.
GaugeCard {
    id: root
    readonly property real t: SystemStats.temp
    hidden: !SystemStats.hasTemp && !root.preview
    value: root.t > 0 ? Math.min(1, root.t / 100) : 0
    valueText: root.t > 0 ? Math.round(root.t) + "°" : "–"
    caption: "TEMP."
    icon: 0xF050F
    detail: SystemStats.hasTemp ? "" : "brak czujnika"
    history: SystemStats.tempHistory
    historyMax: 100
    levelColors: false
    autoTint: root.t >= 85 ? Theme.bad : root.t >= 70 ? Theme.warn : Theme.good

    readonly property bool sampling: root.live || root.preview
    onSamplingChanged: root.sampling ? SystemStats.acquire() : SystemStats.release()
    Component.onCompleted: if (root.sampling) SystemStats.acquire()
    Component.onDestruction: if (root.sampling) SystemStats.release()
}
