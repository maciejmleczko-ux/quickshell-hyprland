import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../common"

// Fullscreen power menu. Open/close via ShellState.powerMenuOpen
// (qs -c hyprshell ipc call shell togglePowerMenu).
Scope {
    id: root

    readonly property var actions: [
        { label: "Lock",     icon: "󰌾", key: "l", color: Theme.accent,
          // loginctl triggers hypridle's lock_cmd; fall back to hyprlock if that fails.
          command: ["sh", "-c", "loginctl lock-session || hyprlock"] },
        { label: "Logout",   icon: "󰍃", key: "e", color: Theme.accentAlt,
          command: ["hyprctl", "dispatch", "exit"] },
        { label: "Suspend",  icon: "󰒲", key: "s", color: Theme.good,
          command: ["systemctl", "suspend"] },
        { label: "Reboot",   icon: "󰜉", key: "r", color: Theme.warn,
          command: ["systemctl", "reboot"] },
        { label: "Shutdown", icon: "󰐥", key: "p", color: Theme.bad,
          command: ["systemctl", "poweroff"] }
    ]

    function close(): void { ShellState.powerMenuOpen = false }

    function run(i: int): void {
        const a = root.actions[i];
        if (!a) return;
        root.close();
        Quickshell.execDetached(a.command);
    }

    function runKey(key: string): void { root.run(root.actions.findIndex(a => a.key === key)) }

    // Direct actions without the menu: qs -c hyprshell ipc call power <function>
    // (bound: lock SUPER+CTRL+L, suspend SUPER+CTRL+S; the rest via SUPER+Escape).
    IpcHandler {
        target: "power"
        function toggleMenu(): void { const v = !ShellState.powerMenuOpen; ShellState.closeAll(); ShellState.powerMenuOpen = v }
        function lock(): void { root.runKey("l") }
        function logout(): void { root.runKey("e") }
        function suspend(): void { root.runKey("s") }
        function reboot(): void { root.runKey("r") }
        function shutdown(): void { root.runKey("p") }
    }

    LazyLoader {
        active: ShellState.powerMenuOpen

        PanelWindow {
            id: win
            // The monitor that had focus when the menu opened (ShellState.overlayScreen).
            screen: ShellState.overlayScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-power"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            property int current: 0

            // ── Layout: one row on wide screens, 2–3 rows on narrow / portrait ones ──
            readonly property int n: root.actions.length
            readonly property int btnW: Theme.px(130)
            readonly property int btnH: Theme.px(140)
            readonly property int btnGap: Theme.gap * 3
            // How many buttons fit side by side (at least 1); portrait monitors use at most 3
            // so the menu is taller than wide, like the screen.
            readonly property int fit: Math.max(1, Math.floor((win.width - Theme.gap * 6 + win.btnGap) / (win.btnW + win.btnGap)))
            readonly property int maxCols: Math.min(win.fit, win.height > win.width ? 3 : win.n)
            // Balanced rows: 5 buttons in 2 rows → 3 + 2, in 3 rows → 2 + 2 + 1.
            readonly property int rowCount: Math.ceil(win.n / win.maxCols)
            readonly property int columns: Math.ceil(win.n / win.rowCount)
            // Button indices per row, e.g. [[0, 1, 2], [3, 4]].
            readonly property var rows: {
                const out = [];
                for (let i = 0; i < win.n; i += win.columns) {
                    const row = [];
                    for (let j = i; j < Math.min(win.n, i + win.columns); j++) row.push(j);
                    out.push(row);
                }
                return out;
            }
            // Up / Down move by a row when the buttons wrap.
            function moveRow(step: int): void {
                if (win.rowCount < 2) { win.current = (win.current + step + win.n) % win.n; return; }
                const next = win.current + step * win.columns;
                if (next >= 0 && next < win.n) win.current = next;
                else if (step > 0) win.current = win.n - 1;
                else win.current = 0;
            }

            Rectangle {
                id: dimmer
                anchors.fill: parent
                color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, 0.6)
                opacity: 0
                Component.onCompleted: opacity = 1
                Behavior on opacity { NumberAnimation { duration: Theme.animMs } }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.close()
                }
            }

            Item {
                id: keys
                anchors.fill: parent
                focus: true
                Component.onCompleted: forceActiveFocus()

                Keys.onPressed: event => {
                    const n = root.actions.length;
                    switch (event.key) {
                    case Qt.Key_Escape:
                        root.close();
                        break;
                    case Qt.Key_Right:
                    case Qt.Key_Tab:
                        win.current = (win.current + 1) % n;
                        break;
                    case Qt.Key_Left:
                    case Qt.Key_Backtab:
                        win.current = (win.current - 1 + n) % n;
                        break;
                    case Qt.Key_Down:
                        win.moveRow(1);
                        break;
                    case Qt.Key_Up:
                        win.moveRow(-1);
                        break;
                    case Qt.Key_Return:
                    case Qt.Key_Enter:
                    case Qt.Key_Space:
                        root.run(win.current);
                        break;
                    default: {
                        const idx = root.actions.findIndex(a => a.key === event.text.toLowerCase());
                        if (idx < 0) return;
                        root.run(idx);
                    }
                    }
                    event.accepted = true;
                }
            }

            // Rows of buttons, each row centred (the last one may be shorter).
            Column {
                anchors.centerIn: parent
                spacing: win.btnGap

                Repeater {
                    model: win.rows

                    delegate: Row {
                        id: buttonRow
                        required property var modelData
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: win.btnGap

                        Repeater {
                            model: buttonRow.modelData

                            delegate: Rectangle {
                                id: btn
                                required property int modelData
                                readonly property int idx: btn.modelData
                                readonly property var action: root.actions[btn.idx]
                                readonly property bool selected: win.current === btn.idx

                                width: win.btnW
                                height: win.btnH
                                radius: Theme.radius * 1.5
                                color: selected ? Theme.surface : Theme.bg
                                border.width: 2
                                border.color: selected ? btn.action.color : Theme.surfaceHi
                                scale: selected ? 1.05 : 1.0
                                Behavior on scale { NumberAnimation { duration: Theme.animMs } }
                                Behavior on color { ColorAnimation { duration: Theme.animMs } }

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    spacing: Theme.gap

                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: btn.action.icon
                                        color: btn.action.color
                                        font.family: Theme.font
                                        font.pixelSize: Theme.px(44)
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: btn.action.label
                                        color: Theme.fg
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSize
                                        font.bold: btn.selected
                                    }
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: "[" + btn.action.key + "]"
                                        color: Theme.fgDim
                                        font.family: Theme.font
                                        font.pixelSize: Theme.fontSizeSmall
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: win.current = btn.idx
                                    onClicked: root.run(btn.idx)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
