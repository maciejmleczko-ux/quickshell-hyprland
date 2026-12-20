import QtQuick
import "../../common"
import "../../services"

// NetworkManager status (services/NetworkState.qml, shared by all bars) as a pill:
// Wi-Fi = accent pill with the SSID, ethernet = accent pill "Ethernet", offline = surface
// pill "Brak sieci".
StatusPill {
    id: root

    readonly property string type: NetworkState.type          // "wifi", "ethernet", ... or "" when offline
    readonly property string connection: NetworkState.connection

    interactive: false
    filled: type !== ""
    icon: type === "wifi" ? "󰖩" : type === "ethernet" ? "󰈀" : type !== "" ? "󰛳" : "󰖪"
    label: type === "wifi" ? connection : type === "ethernet" ? "Ethernet" : type !== "" ? connection : "Brak sieci"
    labelMaxWidth: Theme.px(120)
}
