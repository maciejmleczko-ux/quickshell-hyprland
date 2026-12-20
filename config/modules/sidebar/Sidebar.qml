import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../common"
import "../../services"

// Left sidebar with tools. Open/close via ShellState.sidebarOpen; ShellState.sidebarTab picks
// the tool: "timer" | "stopwatch" | "pomodoro" (→ "Czas" with that tab), "notes", "calendar",
// "system".   qs -c hyprshell ipc call shell openSidebarTab notes
//
// A glass sheet attached to the left screen edge, between the bar and the screen's other
// edge (the window respects exclusive zones, so with Settings.barPosition "bottom" it sits
// above the bar). It slides in from the edge on a spring and leaves the same way. A thin
// icon rail on the very edge switches tools; the active one wears an accent pill.
//
// Keys: Esc closes · Ctrl+1…4 tools · Tab / Shift+Tab next / previous Czas tab ·
// Czas: Space start/pause, R reset, L lap (stopwatch), S skip phase (Pomodoro),
// ↑/↓ ±1 min and E edit (timer) · Kalendarz: ←/→ or PageUp/PageDown month, Home today ·
// Notatki: typing goes to the new-note field.
Scope {
    id: root

    // "time" | "notes" | "calendar" | "system"
    property string tool: "time"
    // "timer" | "stopwatch" | "pomodoro"
    property string timeTab: "timer"
    // Monitor the sidebar opened on (the focused one at that moment).
    property var targetScreen: null

    readonly property var tools: [
        { id: "time", name: "Czas", code: 0xF051B },        // timer-outline
        { id: "notes", name: "Notatki", code: 0xF11D7 },    // note-text-outline
        { id: "calendar", name: "Kalendarz", code: 0xF0E17 }, // calendar-month
        { id: "system", name: "System", code: 0xF012A }     // chart-line
    ]
    readonly property int toolIndex: Math.max(0, root.tools.findIndex(t => t.id === root.tool))

    function close(): void { ShellState.sidebarOpen = false }

    function applyTab(t: string): void {
        if (t === "timer" || t === "stopwatch" || t === "pomodoro") {
            root.timeTab = t;
            root.tool = "time";
        } else if (t === "notes" || t === "calendar" || t === "system") {
            root.tool = t;
        }
    }
    // Remember the choice in ShellState, so the sidebar reopens where it was left.
    function setTool(t: string): void {
        root.tool = t;
        ShellState.sidebarTab = t === "time" ? root.timeTab : t;
    }
    function setTimeTab(t: string): void {
        root.timeTab = t;
        root.tool = "time";
        ShellState.sidebarTab = t;
    }

    Component.onCompleted: root.applyTab(ShellState.sidebarTab)
    Connections {
        target: ShellState
        function onSidebarTabChanged(): void { root.applyTab(ShellState.sidebarTab) }
        function onSidebarOpenChanged(): void {
            if (ShellState.sidebarOpen) {
                root.targetScreen = ShellState.focusedScreen();
                root.applyTab(ShellState.sidebarTab);
            }
        }
    }

    // A tool page that fades / drifts in and is unloaded once it has faded out.
    // (Inline components can't see this file's ids: `current` is set per instance.)
    component Page: Loader {
        id: page
        property bool current: false
        anchors.fill: parent
        active: page.current || page.opacity > 0.01
        opacity: page.current ? 1 : 0
        visible: page.opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Theme.animMs; easing.type: Easing.OutCubic } }
        // Small drift in the direction of travel.
        transform: Translate {
            y: page.current || Theme.reduceMotion ? 0 : Theme.px(8)
            Behavior on y { enabled: !Theme.reduceMotion; PanelSpring {} }
        }
    }

    Presence {
        id: presence
        open: ShellState.sidebarOpen
    }

    LazyLoader {
        active: presence.active

        PanelWindow {
            id: win
            screen: root.targetScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            // Normal exclusion with a zero zone: the window stays clear of the bar's (and
            // dock's) exclusive zones, wherever they are, without reserving space itself.
            exclusiveZone: 0

            WlrLayershell.namespace: "hyprshell-sidebar"
            // Top: above windows; notifications (Overlay) still show above the sidebar.
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: win.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            // While closing, clicks go through.
            mask: win.shown ? null : passThrough
            Region { id: passThrough }

            property bool ready: false
            Component.onCompleted: win.ready = true
            readonly property bool shown: win.ready && ShellState.sidebarOpen
            onShownChanged: if (win.shown) win.focusTool()

            // Sheet width: ~420 px, never more than the screen allows (portrait / small).
            readonly property int sheetW: Math.round(Math.min(Theme.px(420), win.width - Theme.px(16)))
            readonly property int railW: Theme.px(56)
            readonly property int edgeGap: Theme.px(8)

            function focusTool(): void {
                if (root.tool === "notes" && notesLoader.item) notesLoader.item.focusInput();
                else keySink.forceActiveFocus();
            }

            // Click outside the sheet closes (no dimming: the sheet is part of the desktop).
            MouseArea {
                anchors.fill: parent
                enabled: win.shown
                onClicked: root.close()
            }

            Item {
                id: sheet
                width: win.sheetW
                y: win.edgeGap
                height: win.height - win.edgeGap * 2
                // Slides in from (and out to) the left edge.
                x: win.shown || Theme.reduceMotion ? 0 : -(win.sheetW + Theme.px(64))
                Behavior on x { enabled: !Theme.reduceMotion; PanelSpring {} }
                opacity: win.shown ? 1 : 0
                Behavior on opacity {
                    NumberAnimation { duration: win.shown ? Theme.fadeInMs : Theme.fadeOutMs; easing.type: Easing.OutCubic }
                }

                // Swallow clicks so they don't reach the close catcher.
                MouseArea { anchors.fill: parent }

                // Glass, pushed past the left edge so only the right corners are rounded.
                GlassPanel {
                    x: -Theme.radiusLarge
                    width: parent.width + Theme.radiusLarge
                    height: parent.height
                    fill: Theme.glassThick
                }

                FocusScope {
                    id: keys
                    anchors.fill: parent
                    focus: true

                    // Takes the keyboard focus whenever no text field needs it (forcing focus
                    // onto this item, not the scope, also pulls it away from a field that is
                    // still fading out with its page). Its keys bubble up to the handler below.
                    Item {
                        id: keySink
                        focus: true
                    }

                    Keys.onPressed: event => {
                        const ctrl = event.modifiers & Qt.ControlModifier;
                        if (event.key === Qt.Key_Escape) { root.close(); event.accepted = true; return; }
                        if (ctrl && event.key >= Qt.Key_1 && event.key <= Qt.Key_4) {
                            root.setTool(root.tools[event.key - Qt.Key_1].id);
                            Qt.callLater(win.focusTool);
                            event.accepted = true;
                            return;
                        }
                        if (ctrl && (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp)) {
                            const n = root.tools.length;
                            root.setTool(root.tools[(root.toolIndex + (event.key === Qt.Key_PageDown ? 1 : n - 1)) % n].id);
                            Qt.callLater(win.focusTool);
                            event.accepted = true;
                            return;
                        }
                        if (root.tool === "time") {
                            const tabs = ["timer", "stopwatch", "pomodoro"];
                            const ti = tabs.indexOf(root.timeTab);
                            switch (event.key) {
                            case Qt.Key_Tab: root.setTimeTab(tabs[(ti + 1) % 3]); break;
                            case Qt.Key_Backtab: root.setTimeTab(tabs[(ti + 2) % 3]); break;
                            case Qt.Key_Space:
                                if (root.timeTab === "timer") Timers.toggleTimer();
                                else if (root.timeTab === "stopwatch") Timers.toggleStopwatch();
                                else Timers.togglePomodoro();
                                break;
                            case Qt.Key_R:
                                if (root.timeTab === "timer") Timers.resetTimer();
                                else if (root.timeTab === "stopwatch") Timers.resetStopwatch();
                                else Timers.resetPomodoro();
                                break;
                            case Qt.Key_L: Timers.lap(); break;
                            case Qt.Key_S: if (root.timeTab === "pomodoro") Timers.skipPomodoro(); break;
                            case Qt.Key_Up: case Qt.Key_Plus: case Qt.Key_Equal:
                                if (root.timeTab === "timer") Timers.adjustTimer(60000);
                                break;
                            case Qt.Key_Down: case Qt.Key_Minus:
                                if (root.timeTab === "timer") Timers.adjustTimer(-60000);
                                break;
                            case Qt.Key_E: if (timeLoader.item) timeLoader.item.startEditing(); break;
                            default: return;
                            }
                            event.accepted = true;
                        } else if (root.tool === "calendar" && calLoader.item) {
                            switch (event.key) {
                            case Qt.Key_Left: case Qt.Key_PageUp: calLoader.item.shiftMonth(-1); break;
                            case Qt.Key_Right: case Qt.Key_PageDown: calLoader.item.shiftMonth(1); break;
                            case Qt.Key_Home: case Qt.Key_T: calLoader.item.goToday(); break;
                            default: return;
                            }
                            event.accepted = true;
                        } else if (root.tool === "notes" && notesLoader.item && event.text !== "" && !ctrl) {
                            // Typing anywhere starts a new note.
                            notesLoader.item.startTyping(event.text);
                            event.accepted = true;
                        }
                    }

                    // ── Rail ──
                    Item {
                        id: rail
                        z: 2 // tooltips draw over the content
                        width: win.railW
                        height: parent.height

                        readonly property real btn: Theme.px(40)
                        readonly property real step: rail.btn + Theme.px(8)

                        // Active tool pill (slides with a spring).
                        Rectangle {
                            x: (rail.width - rail.btn) / 2
                            y: railCol.y + root.toolIndex * rail.step
                            width: rail.btn
                            height: rail.btn
                            radius: Theme.radiusSmall + Theme.px(4)
                            color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                            Behavior on y { enabled: !Theme.reduceMotion; PanelSpring {} }
                            // Edge marker
                            Rectangle {
                                x: -((rail.width - rail.btn) / 2) + Theme.px(1)
                                anchors.verticalCenter: parent.verticalCenter
                                width: Theme.px(3)
                                height: parent.height * 0.5
                                radius: width / 2
                                color: Theme.accent
                            }
                        }

                        Column {
                            id: railCol
                            y: Theme.px(14)
                            x: (rail.width - rail.btn) / 2
                            spacing: rail.step - rail.btn

                            Repeater {
                                model: root.tools
                                delegate: Item {
                                    id: railBtn
                                    required property var modelData
                                    required property int index
                                    readonly property bool active: root.tool === railBtn.modelData.id
                                    // Running time tool: small dot on the Czas icon.
                                    readonly property bool badge: railBtn.modelData.id === "time" && Timers.running && !railBtn.active
                                    width: rail.btn
                                    height: rail.btn

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: Theme.radiusSmall + Theme.px(4)
                                        color: railMouse.containsMouse && !railBtn.active
                                            ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.07) : "transparent"
                                        Behavior on color { ColorAnimation { duration: Theme.animMs } }
                                    }
                                    Glyph {
                                        anchors.centerIn: parent
                                        code: railBtn.modelData.code
                                        size: Theme.px(19)
                                        color: railBtn.active ? Theme.accent : Theme.fgDim
                                        scale: railMouse.pressed ? Theme.pressScale : 1
                                        Behavior on color { ColorAnimation { duration: Theme.animMs } }
                                        Behavior on scale { NumberAnimation { duration: Theme.pressMs } }
                                    }
                                    Rectangle {
                                        visible: railBtn.badge
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: Theme.px(7)
                                        width: Theme.px(7); height: width; radius: width / 2
                                        color: Theme.accent
                                    }
                                    MouseArea {
                                        id: railMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            root.setTool(railBtn.modelData.id);
                                            Qt.callLater(win.focusTool);
                                        }
                                    }

                                    // Tooltip to the right of the rail.
                                    Rectangle {
                                        z: 100
                                        visible: opacity > 0
                                        opacity: railMouse.containsMouse ? 1 : 0
                                        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                                        x: parent.width + Theme.px(10)
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: tipRow.implicitWidth + Theme.px(16)
                                        height: tipRow.implicitHeight + Theme.px(10)
                                        radius: Theme.radiusSmall
                                        color: Theme.surfaceHi
                                        Row {
                                            id: tipRow
                                            anchors.centerIn: parent
                                            spacing: Theme.px(8)
                                            Text {
                                                text: railBtn.modelData.name
                                                color: Theme.fg
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                                            }
                                            Text {
                                                text: "Ctrl+" + (railBtn.index + 1)
                                                color: Theme.fgDim
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontSizeSmall
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Settings panel (SUPER + ,)
                        ActionButton {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: railClose.top
                            anchors.bottomMargin: Theme.px(4)
                            code: 0xF0493 // cog
                            size: rail.btn
                            variant: "ghost"
                            round: false
                            tip: "Ustawienia"
                            onClicked: {
                                ShellState.closeAll();
                                ShellState.settingsOpen = true;
                            }
                        }

                        // Close
                        ActionButton {
                            id: railClose
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: Theme.px(12)
                            code: 0xF013D // chevron-double-left
                            size: rail.btn
                            variant: "ghost"
                            round: false
                            onClicked: root.close()
                        }

                        // Hairline between rail and content
                        Rectangle {
                            anchors.right: parent.right
                            y: Theme.px(14)
                            width: 1
                            height: parent.height - Theme.px(28)
                            color: Theme.glassEdge
                        }
                    }

                    // ── Content ──
                    Item {
                        id: content
                        anchors.left: rail.right
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: Theme.px(16)

                        // Header: tool name + date / running summary
                        RowLayout {
                            id: header
                            width: parent.width
                            spacing: Theme.px(8)
                            Text {
                                text: root.tools[root.toolIndex].name.toUpperCase()
                                color: Theme.fg
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                                font.weight: Font.Bold
                                font.letterSpacing: Theme.px(2)
                            }
                            Text {
                                Layout.fillWidth: true
                                text: root.tool === "notes" ? (Notes.openCount > 0 ? "· " + Notes.openCount : "")
                                    : root.tool === "time" && Timers.running && Timers.kind !== root.timeTab ? "· " + Timers.label : ""
                                color: Theme.fgDim
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                                elide: Text.ElideRight
                            }
                            // Sound on/off (time tools)
                            ActionButton {
                                visible: root.tool === "time"
                                code: Timers.sound ? 0xF009A : 0xF009B // bell / bell-off
                                size: Theme.px(28)
                                variant: "ghost"
                                tip: Timers.sound ? "Dźwięk włączony" : "Dźwięk wyłączony"
                                tipBelow: true
                                onClicked: Timers.sound = !Timers.sound
                            }
                            ActionButton {
                                code: 0xF0156 // close
                                size: Theme.px(28)
                                variant: "ghost"
                                tip: "Esc"
                                tipBelow: true
                                onClicked: root.close()
                            }
                        }

                        Item {
                            id: pages
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: header.bottom
                            anchors.topMargin: Theme.px(14)
                            anchors.bottom: parent.bottom

                            Page {
                                id: timeLoader
                                current: root.tool === "time"
                                sourceComponent: TimeTool {
                                    tab: root.timeTab
                                    onTabRequested: t => root.setTimeTab(t)
                                    onFocusReturned: keySink.forceActiveFocus()
                                }
                            }
                            Page {
                                id: notesLoader
                                current: root.tool === "notes"
                                sourceComponent: NotesTool {
                                    onEscapePressed: root.close()
                                }
                                onLoaded: if (win.shown && root.tool === "notes") item.focusInput()
                            }
                            Page {
                                id: calLoader
                                current: root.tool === "calendar"
                                sourceComponent: CalendarTool {}
                            }
                            Page {
                                id: sysLoader
                                current: root.tool === "system"
                                sourceComponent: SystemTool {}
                            }
                        }
                    }
                }
            }
        }
    }
}
