import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../common"
import "../../services"

// Desktop widgets of one monitor (WidgetLayer: clocks, system stats, visualizers … from
// Settings.desktopWidgets). A transparent full-screen layer on WlrLayer.Bottom – above the
// wallpaper, below windows – so the widgets are always drawn; they are changed in the
// desktop editor (DesktopEditor.qml, "Edycja pulpitu").
//
// Input: only the widgets, except when the active workspace of this monitor has no windows –
// then the whole layer takes the pointer, for the right-click menu on the empty desktop and
// the "Dostosuj pulpit" pill (Settings.desktopEditButton) that fades in after a second.
// Sampling (SystemStats, cava, clock timers) pauses while tiled windows cover the desktop.
PanelWindow {
    id: win

    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: "hyprshell-widgets"
    WlrLayershell.layer: WlrLayer.Bottom
    // Keyboard only while a widget has a text field open (GitHub name).
    WlrLayershell.keyboardFocus: win.wantsKeyboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(win.screen)
    // Windows on this monitor's active workspace (special workspaces left out).
    readonly property var windowsHere: {
        const ws = win.monitor?.activeWorkspace ?? null;
        if (!ws) return [];
        return Array.from(Hyprland.toplevels.values).filter(t => t.workspace === ws);
    }
    readonly property bool empty: win.windowsHere.length === 0
    // Covered = some tiled (non-floating) window; floating ones leave most of the desktop visible.
    readonly property bool covered: win.windowsHere.some(t => !(t.lastIpcObject?.floating ?? false))

    readonly property bool editingHere: {
        if (!ShellState.desktopEditOpen) return false;
        const s = ShellState.overlayScreen;
        return s ? s.name === win.screen?.name : (win.monitor?.focused ?? Quickshell.screens.length <= 1);
    }
    readonly property bool wantsKeyboard: widgets.frames.some(f => f.content?.wantsKeyboard ?? false)

    mask: win.empty ? fullRegion : widgetRegion
    Region { id: fullRegion; item: fullArea }
    Region { id: widgetRegion; regions: widgets.frames.map(f => f.region) }

    Item { id: fullArea; anchors.fill: parent }

    WidgetLayer {
        id: widgets
        anchors.fill: parent
        screenName: win.screen?.name ?? ""
        live: !win.covered && !win.editingHere
        // The editor draws its own editable copy on top.
        opacity: win.editingHere ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.fadeInMs } }
    }

    // ── Right-click menu on the empty desktop ───────────────
    MouseArea {
        anchors.fill: parent
        z: -1
        enabled: win.empty
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) menu.openAt(mouse.x, mouse.y);
            else menu.shown = false;
        }
    }
    onEmptyChanged: if (!win.empty) menu.shown = false

    GlassPanel {
        id: menu
        shown: false
        function openAt(px: real, py: real): void {
            menu.x = Math.min(px, win.width - menu.width - Theme.px(8));
            menu.y = Math.min(py, win.height - menu.height - Theme.px(8));
            menu.originX = px;
            menu.originY = py;
            menu.shown = true;
        }
        z: 20
        motion: true
        width: Theme.px(230)
        height: menuCol.implicitHeight + Theme.px(12)
        radius: Theme.radius
        shadowBlur: Theme.px(28)
        shadowOffsetY: Theme.px(8)

        Column {
            id: menuCol
            x: Theme.px(6)
            y: Theme.px(6)
            width: parent.width - Theme.px(12)
            Repeater {
                model: [
                    { code: 0xF03EB, text: "Dostosuj pulpit", act: () => ShellState.toggleDesktopEdit() },
                    { code: 0xF0976, text: "Zmień tapetę", act: () => ShellState.toggleAppearance(1) },
                    { code: 0xF03D8, text: "Motywy", act: () => ShellState.toggleAppearance(0) },
                    { code: 0xF08BB, text: "Ustawienia pulpitu", act: () => ShellState.openSettings("desktop") }
                ]
                Rectangle {
                    id: item
                    required property var modelData
                    width: menuCol.width
                    height: Theme.px(34)
                    radius: Theme.concentric(Theme.radius, Theme.px(6))
                    color: itemMouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08) : "transparent"
                    Glyph {
                        x: Theme.px(12)
                        anchors.verticalCenter: parent.verticalCenter
                        code: item.modelData.code
                        size: Theme.fontSizeLarge
                        color: Theme.accent
                    }
                    Text {
                        x: Theme.px(40)
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.modelData.text
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }
                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { menu.shown = false; item.modelData.act(); }
                    }
                }
            }
        }
    }

    // ── "Dostosuj pulpit" pill on the empty desktop ─────────
    property bool pillReady: false
    readonly property bool pillWanted: win.empty && Settings.desktopEditButton !== false && !win.editingHere
                                       && !ShellState.welcomeOpen
    onPillWantedChanged: { win.pillReady = false; if (win.pillWanted) pillDelay.restart(); }
    Component.onCompleted: if (win.pillWanted) pillDelay.restart()
    Timer { id: pillDelay; interval: 1000; onTriggered: win.pillReady = win.pillWanted }

    Rectangle {
        id: pill
        readonly property bool shown: win.pillReady
        anchors.horizontalCenter: parent.horizontalCenter
        y: win.height - height - Theme.px(Settings.dockEnabled && !Settings.dockAutoHide ? 96 : 28)
           + (pill.shown || Theme.reduceMotion ? 0 : Theme.px(12))
        Behavior on y { enabled: !Theme.reduceMotion; PanelSpring {} }
        width: pillRow.implicitWidth + Theme.px(30)
        height: Theme.px(38)
        radius: height / 2
        color: pillMouse.containsMouse ? Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.9) : Theme.glass
        border.width: 1
        border.color: pillMouse.containsMouse ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.5) : Theme.glassEdge
        Behavior on color { ColorAnimation { duration: Theme.animMs } }
        visible: opacity > 0
        opacity: pill.shown ? (pillMouse.containsMouse ? 1 : 0.82) : 0
        Behavior on opacity { NumberAnimation { duration: pill.shown ? 320 : Theme.fadeOutMs; easing.type: Easing.OutCubic } }
        scale: pillMouse.pressed ? Theme.pressScale : 1
        Behavior on scale { NumberAnimation { duration: Theme.pressMs } }

        Row {
            id: pillRow
            anchors.centerIn: parent
            spacing: Theme.px(8)
            Glyph { anchors.verticalCenter: parent.verticalCenter; code: 0xF1355; size: Theme.fontSizeLarge; color: Theme.accent }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Dostosuj pulpit"
                color: Theme.fg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.weight: Font.Medium
            }
        }
        MouseArea {
            id: pillMouse
            anchors.fill: parent
            enabled: pill.shown
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ShellState.toggleDesktopEdit()
        }
    }
}
