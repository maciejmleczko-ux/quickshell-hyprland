import QtQuick
import ".."
import "../../../services"

// "sys-ram": memory use ring + sparkline (services/SystemStats.qml).
GaugeCard {
    id: root
    value: SystemStats.mem
    caption: "PAMIĘĆ"
    icon: 0xF035B
    detail: SystemStats.memTotal > 0 ? (SystemStats.memUsed / 1048576).toFixed(1) + " / " + Math.round(SystemStats.memTotal / 1048576) + " GiB" : ""
    history: SystemStats.memHistory
    showHistory: root.opt("sparkline", true) !== false

    readonly property bool sampling: root.live || root.preview
    onSamplingChanged: root.sampling ? SystemStats.acquire() : SystemStats.release()
    Component.onCompleted: if (root.sampling) SystemStats.acquire()
    Component.onDestruction: if (root.sampling) SystemStats.release()
}
