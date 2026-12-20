import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../../common"
import "../../services"
import "desktop.js" as D

// Desktop editor ("Edycja pulpitu"): SUPER + CTRL + E · the "Dostosuj pulpit" pill or the
// right-click menu on an empty desktop · settings → Pulpit · qs -c hyprshell ipc call desktop toggleEdit
//
// An overlay on the monitor it was opened on (ShellState.overlayScreen): the desktop dims,
// a soft grid appears and an editable copy of the widgets (WidgetLayer, editing) sits on
// top, with handles to move / scale / remove and a gear for options (WidgetOptions). The
// gallery sheet (GallerySheet) slides up from the bottom: click a card to add a widget,
// or drag it onto the desktop. Esc (or Gotowe) closes; every change is already saved.
Scope {
    id: root

    function close(): void { ShellState.desktopEditOpen = false }

    Presence {
        id: presence
        open: ShellState.desktopEditOpen
    }

    LazyLoader {
        active: presence.active

        PanelWindow {
            id: win
            screen: ShellState.overlayScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-desktop-edit"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: win.presented ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: win.presented ? null : passThrough
            Region { id: passThrough }

            property bool ready: false
            Component.onCompleted: win.ready = true
            readonly property bool presented: win.ready && ShellState.desktopEditOpen
            onPresentedChanged: if (win.presented) keyRoot.forceActiveFocus()

            readonly property HyprlandMonitor monitor: Hyprland.monitorFor(win.screen)
            readonly property bool hasWindows: {
                const ws = win.monitor?.activeWorkspace ?? null;
                return ws ? Array.from(Hyprland.toplevels.values).some(t => t.workspace === ws) : false;
            }

            // ── Dim + grid ──────────────────────────────────
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(Theme.scrim.r, Theme.scrim.g, Theme.scrim.b, win.hasWindows ? 0.62 : 0.28)
                opacity: win.presented ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: win.presented ? Theme.fadeInMs : Theme.fadeOutMs } }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: {
                        if (edl.selectedId !== "") edl.selectedId = "";
                        keyRoot.forceActiveFocus();
                    }
                }
            }
            Canvas {
                id: grid
                anchors.fill: parent
                opacity: win.presented ? 0.55 : 0
                Behavior on opacity { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                Connections { target: Theme; function onFgChanged() { grid.requestPaint() } }
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const s = edl.gridStep;
                    const c = Theme.fg;
                    ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, 0.35);
                    const r = Math.max(1, Theme.px(1.2));
                    for (let y = s; y < height; y += s)
                        for (let x = s; x < width; x += s) ctx.fillRect(x - r / 2, y - r / 2, r, r);
                    // Centre lines, a touch stronger.
                    ctx.fillStyle = Qt.rgba(c.r, c.g, c.b, 0.12);
                    ctx.fillRect(Math.round(width / 2), 0, 1, height);
                    ctx.fillRect(0, Math.round(height / 2), width, 1);
                }
            }

            // ── Widgets (editable) ──────────────────────────
            WidgetLayer {
                id: edl
                anchors.fill: parent
                screenName: win.screen?.name ?? ""
                editing: true
                live: true
                opacity: win.presented ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.fadeInMs } }
                onOptionsRequested: (frame, wid) => {
                    edl.selectedId = wid;
                    options.place(frame);
                }
            }

            // Alignment guides
            Repeater {
                model: edl.guideX
                Rectangle {
                    required property real modelData
                    x: Math.round(modelData) - width / 2
                    width: Math.max(1, Theme.px(1.5))
                    height: win.height
                    color: Theme.accent
                    opacity: 0.85
                }
            }
            Repeater {
                model: edl.guideY
                Rectangle {
                    required property real modelData
                    y: Math.round(modelData) - height / 2
                    height: Math.max(1, Theme.px(1.5))
                    width: win.width
                    color: Theme.accent
                    opacity: 0.85
                }
            }

            // ── Toolbar (top) ───────────────────────────────
            GlassPanel {
                id: toolbar
                motion: true
                shown: win.presented
                originX: win.width / 2
                originY: Theme.barAtBottom ? win.height - Theme.islandBottom : Theme.islandBottom
                width: barRow.implicitWidth + Theme.px(16)
                height: Theme.px(48)
                radius: height / 2
                x: Math.round((win.width - width) / 2)
                y: Theme.barAtBottom ? Theme.px(18) : Theme.islandBottom + Theme.gap + Theme.px(6)
                shadowBlur: Theme.px(30)
                MouseArea { anchors.fill: parent }
                Row {
                    id: barRow
                    anchors.verticalCenter: parent.verticalCenter
                    x: Theme.px(18)
                    spacing: Theme.px(12)
                    Glyph { anchors.verticalCenter: parent.verticalCenter; code: 0xF03EB; size: Theme.fontSizeLarge; color: Theme.accent }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Edycja pulpitu"
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + Theme.fontPx(1)
                        font.weight: Font.DemiBold
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: win.width > Theme.px(1100)
                        text: "przeciągnij – przesuń · narożnik – rozmiar · prawy klik – opcje · Esc – gotowe"
                        color: Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: edl.list.length + " " + (edl.list.length === 1 ? "widżet" : edl.list.length % 10 >= 2 && edl.list.length % 10 <= 4 && (edl.list.length % 100 < 10 || edl.list.length % 100 >= 20) ? "widżety" : "widżetów")
                        color: Theme.fgDim
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeSmall
                    }
                    Rectangle {
                        id: done
                        anchors.verticalCenter: parent.verticalCenter
                        width: doneText.implicitWidth + Theme.px(28)
                        height: Theme.px(32)
                        radius: height / 2
                        color: doneMouse.containsMouse ? Qt.lighter(Theme.accent, 1.08) : Theme.accent
                        scale: doneMouse.pressed ? Theme.pressScale : 1
                        Behavior on scale { NumberAnimation { duration: Theme.pressMs } }
                        Text {
                            id: doneText
                            anchors.centerIn: parent
                            text: "Gotowe"
                            color: Theme.bg
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                            font.weight: Font.DemiBold
                        }
                        MouseArea { id: doneMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.close() }
                    }
                }
            }

            // ── Gallery (bottom sheet) ──────────────────────
            GallerySheet {
                id: gallery
                space: win.contentItem
                motion: true
                shown: win.presented
                width: Math.round(Math.min(Theme.px(1180), win.width - Theme.px(48)))
                x: Math.round((win.width - width) / 2)
                y: win.height - height - Theme.px(24) + (win.presented || Theme.reduceMotion ? 0 : Theme.px(60))
                Behavior on y { enabled: !Theme.reduceMotion; PanelSpring {} }
                originX: win.width / 2
                originY: win.height
                onAddRequested: type => {
                    const id = edl.addWidget(type, NaN, NaN);
                    edl.selectedId = id;
                }
                onDragStarted: (type, px, py) => ghost.start(type, px, py)
                onDragMoved: (px, py) => ghost.move(px, py)
                onDragEnded: (px, py) => ghost.drop(px, py)
            }

            // Ghost of a card being dragged out of the gallery.
            Item {
                id: ghost
                property string type: ""
                property var info: null
                readonly property real sz: Theme.uiScale * edl.screenSc
                visible: ghost.type !== ""
                z: 50
                width: ghost.info ? ghost.info.w * ghost.sz : 0
                height: ghost.info ? ghost.info.h * ghost.sz : 0
                function start(t: string, px: real, py: real): void {
                    ghost.info = D.typeInfo(t);
                    ghost.type = t;
                    ghost.move(px, py);
                }
                function move(px: real, py: real): void {
                    ghost.x = px - ghost.width / 2;
                    ghost.y = py - ghost.height / 2;
                }
                function drop(px: real, py: real): void {
                    const t = ghost.type;
                    ghost.type = "";
                    if (!t || isNaN(px) || py >= gallery.y) return; // dropped back on the sheet: cancel
                    edl.selectedId = edl.addWidget(t, px - ghost.width / 2, py - ghost.height / 2);
                }
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -Theme.px(6)
                    radius: Theme.radiusLarge
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.12)
                    border.width: 2
                    border.color: Theme.accent
                }
                Loader {
                    active: ghost.type !== ""
                    source: ghost.info ? Qt.resolvedUrl("widgets/" + ghost.info.file) : ""
                    opacity: 0.85
                    onLoaded: {
                        item.preview = true;
                        item.sc = ghost.sz;
                        item.options = JSON.parse(JSON.stringify(ghost.info.options));
                        item.areaWidth = win.width;
                    }
                }
            }

            // ── Options popover ─────────────────────────────
            WidgetOptions {
                id: options
                host: edl
                wid: edl.selectedId
                escapeTarget: keyRoot
                shown: win.presented && edl.selectedId !== "" && options.w !== null
                z: 40
                onCloseRequested: { edl.selectedId = ""; keyRoot.forceActiveFocus(); }
                // Next to the widget: right of it when there's room, else left; clamped.
                function place(frame: Item): void {
                    const m = Theme.px(18);
                    let px = frame.x + frame.width + m;
                    if (px + options.width > win.width - m) px = frame.x - options.width - m;
                    px = Math.max(m, Math.min(win.width - options.width - m, px));
                    const py = Math.max(Theme.islandBottom + m, Math.min(gallery.y - options.height - m, frame.y));
                    options.x = px;
                    options.y = Math.max(m, py);
                    options.originX = frame.x + frame.width / 2;
                    options.originY = frame.y + frame.height / 2;
                }
            }

            FocusScope {
                id: keyRoot
                anchors.fill: parent
                focus: true
                z: -10
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        if (edl.selectedId !== "") edl.selectedId = "";
                        else root.close();
                        event.accepted = true;
                    } else if ((event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) && edl.selectedId !== "") {
                        edl.removeWidget(edl.selectedId);
                        event.accepted = true;
                    }
                }
            }
        }
    }
}
