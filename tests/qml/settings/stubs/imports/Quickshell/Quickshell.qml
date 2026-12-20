pragma Singleton
import QtQuick
// Records every command the services start (execDetached + Process) in `calls`.
QtObject {
    property var envMap: ({ HOME: "/home/jan", SHELL: "/usr/bin/zsh", TERMINAL: "" })
    property var calls: []
    // command (joined with spaces) regex → stdout text for Process stubs
    property var fakeOut: ({})
    function env(n) { return envMap[n] ?? "" }
    function shellPath(p) { return "/shell/" + p }
    function iconPath(i, b) { return "" }
    function execDetached(cmd) { calls = calls.concat([cmd]) }
    function record(cmd) { calls = calls.concat([cmd]) }
    function outputFor(cmd) {
        const s = cmd.join(" ");
        for (const k in fakeOut) if (new RegExp(k).test(s)) return fakeOut[k];
        return "";
    }
}
