import QtQuick
import "../../common"
import "../../services"

// Bluetooth pill: accent with the device name (or count) when something is connected,
// surface "Wł." / "Wył." otherwise. Click toggles the adapter. BarRight loads this file
// through a Loader, so the bar still works on a Quickshell without Quickshell.Bluetooth.
StatusPill {
    property bool labelAllowed: true

    visible: BluetoothState.available
    filled: BluetoothState.enabled && BluetoothState.count > 0
    icon: BluetoothState.icon
    label: BluetoothState.label
    labelVisible: labelAllowed
    labelMaxWidth: Theme.px(100)

    onClicked: BluetoothState.toggle()
}
