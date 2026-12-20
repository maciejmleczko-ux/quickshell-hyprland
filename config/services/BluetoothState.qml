pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Bluetooth (BlueZ over D-Bus, Quickshell.Bluetooth – available since Quickshell 0.2).
// `available` is false without an adapter (or without bluetoothd): the bar hides its pill.
// Only referenced from modules/island/BluetoothPill.qml, which the bar loads through a
// Loader, so a Quickshell built without the Bluetooth module just drops the pill.
Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: root.adapter !== null
    readonly property bool enabled: root.adapter?.enabled ?? false
    readonly property var connected: root.adapter
        ? root.adapter.devices.values.filter(d => d.connected) : []
    readonly property int count: root.connected.length

    // Short text for the bar: "Wył." / "Wł." / device name / "2 urz."
    readonly property string label: !root.enabled ? "Wył."
        : root.count === 0 ? "Wł."
        : root.count === 1 ? (root.connected[0].name || root.connected[0].deviceName || "1 urz.")
        : root.count + " urz."
    readonly property string icon: !root.enabled ? "󰂲" : root.count > 0 ? "󰂱" : "󰂯"

    function toggle(): void {
        if (root.adapter) root.adapter.enabled = !root.adapter.enabled;
    }
}
