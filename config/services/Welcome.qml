pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../common"

// First-run welcome (modules/welcome/Welcome.qml) and the shell version.
//
// State: ~/.local/state/hyprshell/welcome.json ($XDG_STATE_HOME respected)
//   { "welcomeShown": true, "version": "0.4.0" }
// When the file is missing or welcomeShown is false the welcome opens a few seconds after
// start (ShellState.welcomeOpen). Replay: qs -c hyprshell ipc call shell showWelcome, or
// "Pokaż powitanie ponownie" in the settings panel (O programie).
//
// Version: the VERSION file next to shell.qml (installed copy) or one folder up (the repo,
// `qs -p config`).
Singleton {
    id: root

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/hyprshell"
    readonly property string path: root.stateDir + "/welcome.json"
    property bool loaded: false
    readonly property bool shown: adapter.welcomeShown
    property string version: ""

    // Real name from the passwd GECOS field (getent), else $USER.
    property string userName: Quickshell.env("USER") || ""
    readonly property string firstName: (root.userName.split(/\s+/)[0] || "").trim()

    function markShown(): void {
        adapter.welcomeShown = true;
        adapter.version = root.version;
        root.save();
    }
    function save(): void {
        mkdir.running = true;
    }

    FileView {
        id: file
        path: root.path
        printErrors: false
        onLoaded: { root.loaded = true; root.maybeOpen(); }
        onLoadFailed: error => { root.loaded = true; root.maybeOpen(); }

        JsonAdapter {
            id: adapter
            property bool welcomeShown: false
            property string version: ""
        }
    }
    // The state folder may not exist yet: create it, then write.
    Process {
        id: mkdir
        command: ["mkdir", "-p", root.stateDir]
        onExited: file.writeAdapter()
    }

    function maybeOpen(): void {
        if (!adapter.welcomeShown) openTimer.restart();
    }
    // Give the bar and the wallpaper a moment to appear first.
    Timer {
        id: openTimer
        interval: 2200
        onTriggered: if (!adapter.welcomeShown && !ShellState.welcomeOpen) ShellState.showWelcome()
    }

    Process {
        running: true
        command: ["sh", "-c", "getent passwd \"$(id -un)\" | cut -d: -f5 | cut -d, -f1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = this.text.trim();
                if (n !== "") root.userName = n;
            }
        }
    }

    FileView {
        id: versionFile
        path: Quickshell.shellPath("VERSION")
        printErrors: false
        onLoaded: root.version = versionFile.text().trim()
        onLoadFailed: error => {
            if (String(versionFile.path).indexOf("..") < 0) versionFile.path = Quickshell.shellPath("../VERSION");
        }
    }
}
