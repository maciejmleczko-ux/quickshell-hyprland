import QtQuick
import Quickshell.Io
import "../../common"

// Minimal NetworkManager status, polled via nmcli.
BarButton {
    id: root

    property string type: ""        // "wifi", "ethernet", ... or "" when offline
    property string connection: ""

    icon: type === "wifi" ? "󰖩" : type === "ethernet" ? "󰈀" : type !== "" ? "󰛳" : "󰖪"
    iconColor: type !== "" ? Theme.accent : Theme.fgDim
    label: type !== "" ? connection : "brak sieci"
    labelMaxWidth: Theme.px(110)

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
