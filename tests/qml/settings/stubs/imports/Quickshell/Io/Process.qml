import QtQuick
import Quickshell
// Process stub: logs the command, feeds Quickshell.outputFor(command) to `stdout`, exits 0.
Item {
    id: p
    property var command: []
    property bool running: false
    property var stdout: null
    property var stderr: null
    signal exited(int code, int status)
    onRunningChanged: if (running) {
        Quickshell.record(command);
        Qt.callLater(() => {
            if (p.stdout) { p.stdout.text = Quickshell.outputFor(p.command); p.stdout.streamFinished(); }
            p.running = false;
            p.exited(0, 0);
        });
    }
}
