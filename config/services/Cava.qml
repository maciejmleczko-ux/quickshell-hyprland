pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../modules/media/parse.js" as Parse

// Audio spectrum from cava (package `cava`), raw ASCII frames on stdout.
//
// cava only runs while something on screen needs it: a consumer calls acquire() when it
// appears and release() when it goes away (or binds `Cava.consumers` through a
// Component.onCompleted / onDestruction pair), Settings.visualizerEnabled is on and a
// player is playing. `values` holds `bars` numbers in 0..1 (all zero while stopped).
//
//   Component.onCompleted: Cava.acquire()
//   Component.onDestruction: Cava.release()
//   Repeater { model: Cava.bars; Rectangle { height: Cava.values[index] * 40 } }
Singleton {
    id: root

    readonly property int bars: 32
    // 60 fps, 30 in the low performance mode (services/Performance.qml). A change restarts
    // a running cava with the new config.
    readonly property int framerate: Performance.cavaFps > 0 ? Performance.cavaFps : 60
    onFramerateChanged: if (proc.running) { proc.running = false; restart.restart(); }
    readonly property int maxRange: 100

    // false until `command -v cava` succeeded.
    property bool available: false
    property bool checked: false
    property int consumers: 0
    readonly property bool running: proc.running

    property var values: root.zeros()

    function acquire(): void { root.consumers++ }
    function release(): void { root.consumers = Math.max(0, root.consumers - 1) }

    function zeros(): var {
        const a = [];
        for (let i = 0; i < root.bars; i++) a.push(0);
        return a;
    }

    // Wanted: visible consumer + setting + something playing. A short grace period on
    // pause keeps cava alive across track changes (no restart stutter).
    readonly property bool wanted: root.available && Settings.visualizerEnabled
        && root.consumers > 0 && (Media.playing || graceTimer.running)
    onWantedChanged: {
        proc.running = root.wanted; // imperative: the process also stops on its own
        if (!root.wanted) root.values = root.zeros();
    }

    Connections {
        target: Media
        function onPlayingChanged() { if (!Media.playing) graceTimer.restart() }
    }
    Timer { id: graceTimer; interval: 3000 }

    readonly property string configPath: Quickshell.cachePath("cava.conf")

    Process {
        id: check
        running: true
        command: ["sh", "-c", "command -v cava >/dev/null 2>&1"]
        onExited: code => { root.available = code === 0; root.checked = true }
    }

    Process {
        id: proc
        // Write the generated config next to the cache, then replace the shell with cava.
        command: ["sh", "-c", "mkdir -p \"$(dirname \"$2\")\" && printf '%s' \"$1\" > \"$2\" && exec cava -p \"$2\"",
                  "sh", Parse.cavaConfig(root.bars, root.framerate, root.maxRange), root.configPath]
        stdout: SplitParser {
            onRead: data => {
                const v = Parse.parseCavaLine(data, root.maxRange, root.bars);
                if (v !== null) root.values = v;
            }
        }
        stderr: SplitParser {
            onRead: data => console.warn("hyprshell: cava:", data)
        }
        onExited: (code, status) => {
            root.values = root.zeros();
            // Crashed while still wanted (e.g. no audio server yet): retry later.
            if (root.wanted && code !== 0) retry.restart();
        }
    }

    // Restart after a framerate change (once the old process is gone).
    Timer {
        id: restart
        interval: 100
        onTriggered: if (root.wanted && !proc.running) proc.running = true
    }

    Timer {
        id: retry
        interval: 5000
        onTriggered: if (root.wanted && !proc.running) proc.running = true
    }
}
