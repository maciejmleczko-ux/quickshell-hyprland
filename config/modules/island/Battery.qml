import QtQuick
import Quickshell.Services.UPower
import "../../common"

// Laptop battery from UPower's aggregate display device. Hidden on desktops.
BarButton {
    id: root

    readonly property UPowerDevice device: UPower.displayDevice
    readonly property bool present: device !== null && device.isLaptopBattery && device.isPresent
    readonly property int percent: present ? Math.round(device.percentage * 100) : 0
    readonly property bool charging: present
        && (device.state === UPowerDeviceState.Charging
            || device.state === UPowerDeviceState.FullyCharged
            || device.state === UPowerDeviceState.PendingCharge)

    readonly property var levels: ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]

    // BarRow hides it on the narrowest screens.
    property bool shown: true

    visible: present && shown
    icon: charging ? "󰂄" : levels[Math.min(10, Math.floor(percent / 10))]
    iconColor: charging ? Theme.good : percent <= 15 ? Theme.bad : percent <= 30 ? Theme.warn : Theme.fg
    label: percent + "%"
    labelMono: true
}
