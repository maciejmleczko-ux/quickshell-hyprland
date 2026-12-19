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
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-power"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            property int current: 0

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
                    case Qt.Key_Down:
                    case Qt.Key_Tab:
                        win.current = (win.current + 1) % n;
                        break;
                    case Qt.Key_Left:
                    case Qt.Key_Up:
                    case Qt.Key_Backtab:
                        win.current = (win.current - 1 + n) % n;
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

            RowLayout {
                anchors.centerIn: parent
                spacing: Theme.gap * 3

                Repeater {
                    model: root.actions

                    delegate: Rectangle {
                        id: btn
                        required property var modelData
                        required property int index
                        readonly property bool selected: win.current === index

                        implicitWidth: 130
                        implicitHeight: 140
                        radius: Theme.radius * 1.5
                        color: selected ? Theme.surface : Theme.bg
                        border.width: 2
                        border.color: selected ? modelData.color : Theme.surfaceHi
                        scale: selected ? 1.05 : 1.0
                        Behavior on scale { NumberAnimation { duration: Theme.animMs } }
                        Behavior on color { ColorAnimation { duration: Theme.animMs } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Theme.gap

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: btn.modelData.icon
                                color: btn.modelData.color
                                font.family: Theme.font
                                font.pixelSize: 44
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: btn.modelData.label
                                color: Theme.fg
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.bold: btn.selected
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "[" + btn.modelData.key + "]"
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: win.current = btn.index
                            onClicked: root.run(btn.index)
                        }
                    }
                }
            }
        }
    }
}
