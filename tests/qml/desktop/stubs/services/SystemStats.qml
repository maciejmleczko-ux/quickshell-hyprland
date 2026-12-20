pragma Singleton
import QtQuick
QtObject {
    property int consumers: 0
    function acquire() { consumers++ }
    function release() { consumers = Math.max(0, consumers - 1) }
    property real cpu: 0.37
    property var cpuHistory: [0.2, 0.3, 0.25, 0.5, 0.42, 0.37, 0.6, 0.45, 0.37]
    property real memTotal: 32 * 1048576
    property real memUsed: 11.4 * 1048576
    readonly property real mem: memUsed / memTotal
    property var memHistory: [0.3, 0.32, 0.34, 0.35, 0.36]
    property real rxRate: 2.4e6
    property real txRate: 3.1e5
    property var rxHistory: [1e5, 5e5, 2e6, 2.4e6, 1.2e6]
    property var txHistory: [1e4, 5e4, 3e5, 2e5, 3.1e5]
    property real temp: 54
    property bool hasTemp: true
    property var tempHistory: [50, 52, 54]
    property real uptime: 93784
    property string load: "0.42  0.51  0.48"
    property bool hasBattery: false
    property real battery: 0
    property string batteryStatus: ""
    readonly property bool charging: false
    property var disks: ({ "/": { used: 2.1e11, size: 5e11 } })
    function watchMount(m) {}
    function unwatchMount(m) {}
}
