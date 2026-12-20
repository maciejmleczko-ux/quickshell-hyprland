pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// NetworkManager status for the bar's network pill (modules/island/Network.qml), shared by
// every monitor's bar.
//
// Event-driven: `nmcli monitor` stays running and prints a line whenever NetworkManager's
// state, connectivity or a device changes; each burst of lines triggers one
// `nmcli -t -f TYPE,STATE,CONNECTION device` (debounced). A slow safety poll (60 s) catches
// anything the monitor does not report (e.g. a renamed connection). Before, every bar
// polled nmcli every 5 s – one process per monitor every 5 s.
// When the monitor cannot run (no nmcli / NetworkManager) it is retried every 30 s.
Singleton {
    id: root

    property string type: ""        // "wifi", "ethernet", ... or "" when offline
    property string connection: ""

    // Lines look like: TYPE:STATE:CONNECTION  (e.g. "wifi:connected:Home")
    function parse(output: string): void {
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

    function refresh(): void {
        if (query.running) queryAgain.restart();
        else query.running = true;
    }

    Process {
        id: query
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.parse(this.text)
        }
    }

    Process {
        id: monitor
        // Line-buffered when stdbuf (coreutils) exists – nmcli's stdout is a pipe here.
        command: ["sh", "-c", "if command -v stdbuf >/dev/null 2>&1; then exec stdbuf -oL nmcli monitor; else exec nmcli monitor; fi"]
        running: true
        stdout: SplitParser {
            onRead: data => debounce.restart()
        }
        onExited: (code, status) => monitorRetry.restart()
    }

    // A connection change prints several lines in a row: query once they settle.
    Timer { id: debounce; interval: 400; onTriggered: root.refresh() }
    Timer { id: queryAgain; interval: 500; onTriggered: root.refresh() }
    Timer {
        id: monitorRetry
        interval: 30000
        onTriggered: { monitor.running = true; root.refresh(); }
    }
    Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: root.refresh()
    }
}
