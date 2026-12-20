import QtQuick
import Quickshell.Services.SystemTray
import "../../common"
import "../../services"

// Right group of the bar:
//   tray · keyboard layout · [Wi-Fi] [Bluetooth] [volume] [battery] · DND · power
// Tiers (IslandWindow.tier): 3 everything · 2 no SSID / Bluetooth name, long tray → overflow
// · 1 icons only, tray in an overflow popup · 0 volume icon + power only.
Row {
    id: root

    property int tier: 3
    readonly property bool fullTray: root.tier >= 3 || (root.tier === 2 && SystemTray.items.values.length <= 6)
    readonly property bool minimal: root.tier === 0

    spacing: Theme.px(6)

    Tray {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.fullTray
    }
    // Narrower tiers: the whole tray behind one button (popup).
    TrayOverflow {
        anchors.verticalCenter: parent.verticalCenter
        active: root.tier >= 1 && !root.fullTray
    }
    KeyboardChip {
        anchors.verticalCenter: parent.verticalCenter
        visible: KeyboardLayout.multiple && KeyboardLayout.code !== "" && !root.minimal
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.px(5)

        Network {
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.minimal
            labelVisible: root.tier >= 3
        }
        // Loaded dynamically: a Quickshell without the Bluetooth module just has no pill.
        Loader {
            anchors.verticalCenter: parent.verticalCenter
            active: !root.minimal
            visible: item !== null && item.visible
            source: "BluetoothPill.qml"
            onLoaded: item.labelAllowed = Qt.binding(() => root.tier >= 3)
        }
        Volume {
            anchors.verticalCenter: parent.verticalCenter
            labelVisible: root.tier >= 2
        }
        Battery {
            anchors.verticalCenter: parent.verticalCenter
            shown: !root.minimal
            labelVisible: root.tier >= 1
        }
    }

    BarButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.minimal
        icon: ShellState.dndEnabled ? "󰂛" : "󰂚"
        iconColor: ShellState.dndEnabled ? Theme.warn : Theme.fgDim
        highlighted: ShellState.dndEnabled
        onClicked: ShellState.dndEnabled = !ShellState.dndEnabled
    }
    BarButton {
        anchors.verticalCenter: parent.verticalCenter
        icon: "󰐥"
        iconColor: Theme.bad
        highlighted: ShellState.powerMenuOpen
        onClicked: ShellState.powerMenuOpen = !ShellState.powerMenuOpen
    }
}
