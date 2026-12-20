import QtQuick
import ".."
import "../../../services"

// "sys-cpu": CPU load ring + sparkline (services/SystemStats.qml).
GaugeCard {
    id: root
    value: SystemStats.cpu
    caption: "PROCESOR"
    icon: 0xF0EE0
    detail: SystemStats.hasTemp ? Math.round(SystemStats.temp) + "°C" : ""
    history: SystemStats.cpuHistory
    showHistory: root.opt("sparkline", true) !== false

    readonly property bool sampling: root.live || root.preview
    onSamplingChanged: root.sampling ? SystemStats.acquire() : SystemStats.release()
    Component.onCompleted: if (root.sampling) SystemStats.acquire()
    Component.onDestruction: if (root.sampling) SystemStats.release()
}
