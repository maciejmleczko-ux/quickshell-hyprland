import QtQuick
import ".."
import "../../../common"
import "../../../services"

// "sys-battery": charge of the first battery (/sys/class/power_supply/BAT*); hidden on
// machines without one (shown as a placeholder in the editor).
GaugeCard {
    id: root
    readonly property real b: SystemStats.battery
    hidden: !SystemStats.hasBattery && !root.preview
    value: SystemStats.hasBattery ? root.b : (root.preview ? 0.76 : 0)
    valueText: SystemStats.hasBattery || root.preview ? Math.round(root.value * 100) + "%" : "–"
    caption: "BATERIA"
    icon: SystemStats.charging ? 0xF0084 : 0xF0079
    detail: !SystemStats.hasBattery ? (root.preview ? "" : "brak baterii")
        : SystemStats.batteryStatus === "Charging" ? "ładowanie"
        : SystemStats.batteryStatus === "Full" ? "naładowana" : ""
    showHistory: false
    levelColors: false
    autoTint: SystemStats.charging ? Theme.good : root.value <= 0.15 ? Theme.bad : root.value <= 0.3 ? Theme.warn : Theme.good

    readonly property bool sampling: root.live || root.preview
    onSamplingChanged: root.sampling ? SystemStats.acquire() : SystemStats.release()
    Component.onCompleted: if (root.sampling) SystemStats.acquire()
    Component.onDestruction: if (root.sampling) SystemStats.release()
}
