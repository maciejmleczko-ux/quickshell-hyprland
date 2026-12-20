import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../common"

// Fullscreen power menu. Open/close via ShellState.powerMenuOpen
// (qs -c hyprshell ipc call shell togglePowerMenu).
//
// A row of glass tiles (wraps on narrow / portrait screens) that scales and fades out of
// the Dynamic Island and back into it. Destructive actions (Uruchom ponownie, Wyłącz) are
// tinted with warn / bad only while hovered or selected.
Scope {
    id: root

    readonly property var actions: [
        { label: "Zablokuj", icon: "󰌾", key: "l", color: Theme.accent, destructive: false,
          // loginctl triggers hypridle's lock_cmd; fall back to hyprlock if that fails.
          command: ["sh", "-c", "loginctl lock-session || hyprlock"] },
        { label: "Wyloguj", icon: "󰍃", key: "e", color: Theme.accentAlt, destructive: false,
          command: ["hyprctl", "dispatch", "exit"] },
        { label: "Uśpij", icon: "󰒲", key: "s", color: Theme.good, destructive: false,
          command: ["systemctl", "suspend"] },
        { label: "Uruchom ponownie", icon: "󰜉", key: "r", color: Theme.warn, destructive: true,
          command: ["systemctl", "reboot"] },
        { label: "Wyłącz", icon: "󰐥", key: "p", color: Theme.bad, destructive: true,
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

    // Keeps the window alive while the exit animation plays (common/Presence.qml).
    Presence {
        id: presence
        open: ShellState.powerMenuOpen
    }

    LazyLoader {
        active: presence.active

        PanelWindow {
            id: win
            // The monitor that had focus when the menu opened (ShellState.overlayScreen).
            screen: ShellState.overlayScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-power"
            WlrLayershell.layer: WlrLayer.Overlay
            // While closing: no keyboard grab, clicks go through.
            WlrLayershell.keyboardFocus: win.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: win.shown ? null : passThrough
            Region { id: passThrough }

            property bool ready: false
            Component.onCompleted: win.ready = true
            readonly property bool shown: win.ready && ShellState.powerMenuOpen
            onShownChanged: if (win.shown) keys.forceActiveFocus()

            property int current: 0

            // ── Layout: one row on wide screens, 2–3 rows on narrow / portrait ones ──
            readonly property int n: root.actions.length
            readonly property int btnW: Theme.px(136)
            readonly property int btnH: Theme.px(148)
            readonly property int btnGap: Theme.gap * 2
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

            Scrim {
                shown: win.shown
                onDismissed: root.close()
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

            // Motion wrapper: the whole group grows out of the island and retreats into it.
            GlassPanel {
                id: group
                material: false
                motion: true
                shown: win.shown
                originX: win.width / 2
                originY: Theme.barAtBottom ? win.height - Theme.islandBottom : Theme.islandBottom
                width: tiles.implicitWidth
                height: tiles.implicitHeight
                x: Math.round((win.width - width) / 2)
                y: Math.round((win.height - height) / 2)

                // Rows of tiles, each row centred (the last one may be shorter).
                Column {
                    id: tiles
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

                                delegate: GlassPanel {
                                    id: btn
                                    required property int modelData
                                    readonly property int idx: btn.modelData
                                    readonly property var action: root.actions[btn.idx]
                                    readonly property bool selected: win.current === btn.idx
                                    // Destructive actions show their colour only when selected.
                                    readonly property color tint: btn.action.destructive ? btn.action.color : Theme.fg

                                    width: win.btnW
                                    height: win.btnH
                                    radius: Theme.radiusLarge
                                    shadowBlur: Theme.px(28)
                                    shadowOffsetY: Theme.px(10)
                                    fill: btn.selected
                                        ? (btn.action.destructive
                                            ? Qt.tint(Theme.glassThick, Qt.rgba(btn.tint.r, btn.tint.g, btn.tint.b, 0.22))
                                            : Qt.tint(Theme.glassThick, Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.10)))
                                        : Theme.glass
                                    Behavior on fill { ColorAnimation { duration: Theme.animMs } }

                                    scale: btnMouse.pressed ? Theme.pressScale : 1
                                    Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

                                    // Focus ring (keyboard selection), concentric with the tile.
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: parent.radius
                                        color: "transparent"
                                        border.width: 2
                                        border.color: btn.action.destructive ? btn.tint : Theme.accent
                                        opacity: btn.selected ? 0.9 : 0
                                        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                                    }

                                    ColumnLayout {
                                        anchors.centerIn: parent
                                        width: parent.width - Theme.padding * 2
                                        spacing: Theme.px(6)

                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: btn.action.icon
                                            color: btn.selected ? btn.tint : Theme.fg
                                            font.family: Theme.fontMono
                                            font.pixelSize: Theme.fontPx(40)
                                            Behavior on color { ColorAnimation { duration: Theme.animMs } }
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            Layout.topMargin: Theme.px(4)
                                            horizontalAlignment: Text.AlignHCenter
                                            text: btn.action.label
                                            color: Theme.fg
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 2
                                            font.family: Theme.font
                                            font.pixelSize: Theme.fontSize
                                            font.weight: btn.selected ? Font.DemiBold : Font.Medium
                                        }
                                        // Key hint as a small keycap.
                                        Rectangle {
                                            Layout.alignment: Qt.AlignHCenter
                                            implicitWidth: Math.max(implicitHeight, keyText.implicitWidth + Theme.px(10))
                                            implicitHeight: keyText.implicitHeight + Theme.px(4)
                                            radius: Theme.px(5)
                                            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.8)
                                            Rectangle {
                                                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
                                                height: 2
                                                radius: 1
                                                color: Theme.surfaceHi
                                            }
                                            Text {
                                                id: keyText
                                                anchors.centerIn: parent
                                                anchors.verticalCenterOffset: -1
                                                text: btn.action.key.toUpperCase()
                                                color: Theme.fgDim
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontSizeSmall
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: btnMouse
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
}
