pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Backlight brightness through `brightnessctl`.
Singleton {
    id: root

    property real brightness: 0
    property bool available: false

    // Minimum brightness we allow setting, so the screen never goes fully black.
    readonly property real minimum: 0.01
    property real _pending: -1

    function refresh(): void {
        if (!reader.running) reader.running = true;
    }

    function setBrightness(v: real): void {
        if (!root.available) return;
        const clamped = Math.max(root.minimum, Math.min(1, v));
        root.brightness = clamped; // optimistic update so the OSD reacts at once
        if (writer.running) {
            root._pending = clamped;
            return;
        }
        root._write(clamped);
    }

    function changeBrightness(delta: real): void {
        root.setBrightness(Math.round((root.brightness + delta) * 100) / 100);
    }

    function _write(v: real): void {
        writer.command = ["brightnessctl", "-q", "set", Math.round(v * 100) + "%"];
        writer.running = true;
    }

    // Output of `brightnessctl -m`: device,class,current,percent%,max
    Process {
        id: reader
        command: ["brightnessctl", "-m"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const line = this.text.trim().split("\n")[0] ?? "";
                const f = line.split(",");
                const cur = parseInt(f[2]);
                const max = parseInt(f[4]);
                if (f.length >= 5 && max > 0 && !isNaN(cur)) {
                    root.brightness = cur / max;
                    root.available = true;
                } else {
                    root.available = false;
                }
            }
        }
        onExited: (code, status) => { if (code !== 0) root.available = false }
    }

    Process {
        id: writer
        onExited: (code, status) => {
            if (root._pending >= 0) {
                const v = root._pending;
                root._pending = -1;
                root._write(v);
            } else {
                root.refresh();
            }
        }
    }

    // Pick up changes made outside the shell (e.g. other tools, auto-brightness).
    Timer {
        interval: 5000
        running: root.available
        repeat: true
        onTriggered: if (!writer.running) root.refresh()
    }
}
