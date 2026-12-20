import QtQuick
import Quickshell.Io
import "../../common"

// NetworkManager status (polled via nmcli) as a pill: Wi-Fi = accent pill with the SSID,
// ethernet = accent pill "Ethernet", offline = surface pill "Brak sieci".
StatusPill {
    id: root

    property string type: ""        // "wifi", "ethernet", ... or "" when offline
    property string connection: ""

    interactive: false
    filled: type !== ""
    icon: type === "wifi" ? "󰖩" : type === "ethernet" ? "󰈀" : type !== "" ? "󰛳" : "󰖪"
    label: type === "wifi" ? connection : type === "ethernet" ? "Ethernet" : type !== "" ? connection : "Brak sieci"
    labelMaxWidth: Theme.px(120)

    function parse(output: string): void {
        // Lines look like: TYPE:STATE:CONNECTION  (e.g. "wifi:connected:Home")
        for (const line of output.trim().split("\n")) {
            const [devType, state, ...rest] = line.split(":");
            if (state && state.startsWith("connected") && devType !== "loopback") {
                root.type = devType;
                root.connection = rest.join(":").replace(/\\:/g, ":");
                return;
            }
        }
        root.type = "";
        root.connection = "";
    }

    Process {
        id: nmcli
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        running: true
        stdout: StdioCollector {
            id: collector
            onStreamFinished: root.parse(collector.text)
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: nmcli.running = true
    }
}
