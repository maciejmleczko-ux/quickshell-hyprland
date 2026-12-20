import QtQuick
import "../../common"
import "../../services"

// Running timer / stopwatch / pomodoro indicator ("⏱ 00:02"), from services/Timers.qml.
// Guarded with `typeof`: without the Timers service the chip simply stays hidden.
// Click opens the sidebar on the matching tool (toggles it when that tool is showing).
BarButton {
    id: root

    readonly property var timers: typeof Timers !== "undefined" ? Timers : null
    readonly property string kind: root.timers?.kind ?? "timer"

    visible: root.timers !== null && (root.timers.running ?? false)
    // mdi timer-sand (countdown) · timer (stopwatch) · fire (pomodoro focus)
    icon: String.fromCodePoint(root.kind === "stopwatch" ? 0xF051B : root.kind === "pomodoro" ? 0xF0238 : 0xF051F)
    iconColor: root.kind === "pomodoro" ? Theme.bad : Theme.warn
    label: root.timers?.label ?? ""
    highlighted: ShellState.sidebarOpen && ShellState.sidebarTab === root.kind

    onClicked: {
        const v = !(ShellState.sidebarOpen && ShellState.sidebarTab === root.kind);
        ShellState.closeAll();
        ShellState.sidebarTab = root.kind;
        ShellState.sidebarOpen = v;
    }
}
