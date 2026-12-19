import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import "../../common"
import "../../services"

// One Dynamic Island window (Island.qml creates one per screen). The island IS
// the top bar: a floating black pill centred at the top that shows the bar row
// and morphs into the media player / notification peek / volume-brightness peek.
//
// The window spans the screen width and is tall enough for the biggest state,
// but is transparent and only the pill takes input (mask). It reserves just the
// compact bar's height (exclusiveZone) so tiled windows start below the pill.
PanelWindow {
    id: win

    required property var island

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(win.screen)
    // Peeks (notification / OSD) only on the focused monitor.
    readonly property bool peeksHere: Quickshell.screens.length <= 1 || (win.monitor?.focused ?? false)

    // ── Geometry ────────────────────────────────────────────
    readonly property int topMargin: Theme.islandTop
    readonly property int sideMargin: 12
    readonly property int barH: Theme.barHeight
    readonly property int screenW: win.width > 0 ? win.width : (win.screen?.width ?? 1920)
    // Widest the pill may get on this screen (every state is clamped to it: screen width - 24).
    readonly property int maxPillW: Math.max(160, win.screenW - win.sideMargin * 2)

    // ── Responsive tier ─────────────────────────────────────
    // From this screen's logical width (after Hyprland scale and rotation, so a 1080p
    // monitor with `transform, 1` is 1080 wide), divided by Theme.uiScale:
    //   3 full     ≥ 1600        everything
    //   2 medium   1100 – 1599   shorter window title, network label hidden
    //                            (tray with more than 6 icons → overflow button)
    //   1 compact   760 – 1099   no title, icons only, tray → one overflow button with a
    //                            popup, workspaces as dots. Portrait monitors stay compact
    //                            up to 1279, so the usual 1080/1200-wide ones get it.
    //   0 minimal   < 760        launcher · workspace dots · clock · media dot · volume icon · power
    readonly property real tierWidth: win.screenW / Theme.uiScale
    readonly property bool portrait: (win.screen?.height ?? 0) > win.screenW
    readonly property int tier: win.tierWidth >= 1600 ? 3
                              : win.tierWidth >= (win.portrait ? 1280 : 1100) ? 2
                              : win.tierWidth >= 760 ? 1 : 0
    readonly property int barW: Math.min(win.maxPillW, Math.ceil(barRow.implicitWidth))
    // Expanded states keep the bar's width when it is in their comfortable range,
    // otherwise they narrow/widen to it while growing downward.
    readonly property int mediaW: win.fitW(win.barW, Theme.px(380), Theme.px(520))
    readonly property int mediaH: Theme.px(156)
    readonly property int notifW: win.fitW(win.barW, Theme.px(360), Theme.px(520))
    readonly property int notifH: Theme.px(84)
    readonly property int osdW: win.fitW(win.barW, Theme.px(300), Theme.px(420))
    readonly property int osdH: Theme.px(46)
    readonly property int maxH: Math.max(win.mediaH, win.notifH, win.osdH)
    // Room below the largest state for the springy overshoot.
    readonly property int slack: 24

    function fitW(w: int, lo: int, hi: int): int {
        return Math.min(win.maxPillW, Math.max(lo, Math.min(hi, w)));
    }

    // ── State ───────────────────────────────────────────────
    readonly property bool pillHovered: pillHover.hovered
    // Pointer over the clock/media cluster of the bar row.
    readonly property bool zonePointer: win.mode === "bar" && pillHover.hovered
        && barRow.inZone(pillHover.point.position.x - barPage.x - barRow.x)
    // Hovering the cluster expands the media player (if there is one)...
    readonly property bool zoneEngaged: win.zonePointer && Media.hasPlayer && !win.hoverSuppressed
    // ...except right after it was collapsed by a click, until the pointer leaves the cluster.
    property bool hoverSuppressed: false
    // Expanded by hover; stays true while the pointer is on the expanded pill.
    property bool hoverHeld: false
    // Expanded by a click.
    property bool pinned: false
    readonly property bool expanded: win.hoverHeld || win.pinned

    // Priority: osd peek > notification peek > expanded media > compact bar.
    readonly property string mode: {
        if (win.island.osdShown && win.peeksHere) return "osd";
        if (win.island.notifShown && win.peeksHere) return "notif";
        if (Media.hasPlayer && win.expanded) return "mediaFull";
        return "bar";
    }

    readonly property int targetW: {
        switch (win.mode) {
        case "osd": return win.osdW;
        case "notif": return win.notifW;
        case "mediaFull": return win.mediaW;
        default: return win.barW;
        }
    }
    readonly property int targetH: {
        switch (win.mode) {
        case "osd": return win.osdH;
        case "notif": return win.notifH;
        case "mediaFull": return win.mediaH;
        default: return win.barH;
        }
    }
    readonly property real targetRadius: win.mode === "bar" ? win.barH / 2 : Math.min(win.targetH / 2, Theme.px(28))

    onZonePointerChanged: if (!win.zonePointer) win.hoverSuppressed = false
    onZoneEngagedChanged: win.zoneEngaged ? enterTimer.restart() : enterTimer.stop()
    onPillHoveredChanged: {
        if (win.pillHovered) leaveTimer.stop();
        else if (win.expanded) leaveTimer.restart();
    }
    onModeChanged: {
        // A click-collapse with the pointer already off the cluster must not block the next hover.
        if (win.mode === "bar") Qt.callLater(() => { if (!win.zonePointer) win.hoverSuppressed = false; });
    }

    function expandMedia(): void {
        if (!Media.hasPlayer) return;
        enterTimer.stop();
        leaveTimer.stop();
        win.pinned = true;
        win.hoverHeld = true;
    }
    // SUPER+I (qs -c hyprshell ipc call island toggle): only the focused monitor reacts.
    Connections {
        target: ShellState
        function onIslandToggleRequested(): void {
            if (!win.peeksHere) return;
            if (win.mode === "mediaFull") win.collapse();
            else win.expandMedia();
        }
    }

    function collapse(): void {
        enterTimer.stop();
        win.pinned = false;
        win.hoverHeld = false;
        win.hoverSuppressed = true;
    }

    // Hover intent: brushing past the clock on the way to a workspace shouldn't open the player.
    Timer {
        id: enterTimer
        interval: 180
        onTriggered: if (win.zoneEngaged) { leaveTimer.stop(); win.hoverHeld = true; }
    }
    // Stays open for a moment after the pointer leaves, so the pill doesn't flicker.
    Timer {
        id: leaveTimer
        interval: 250
        onTriggered: {
            win.hoverHeld = false;
            win.pinned = false;
        }
    }

    // ── Window ──────────────────────────────────────────────
    anchors {
        top: true
        left: true
        right: true
    }
    // Reserve only the compact bar (setting exclusiveZone switches exclusionMode to Normal).
    // SUPER+SHIFT+B (ShellState.barHidden) hides the compact bar and frees its space.
    exclusiveZone: ShellState.barHidden ? 0 : win.barH + win.topMargin
    color: "transparent"
    // Hide over fullscreen windows.
    visible: !(win.monitor?.activeWorkspace?.hasFullscreen ?? false)

    WlrLayershell.namespace: "hyprshell-island"
    // Top: above normal windows; launcher / power menu / pickers / popups are Overlay, so they stay above.
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    implicitHeight: win.topMargin + win.maxH + win.slack

    // Compact bar hidden (ShellState.barHidden): nothing drawn, nothing takes input.
    readonly property bool barConcealed: ShellState.barHidden && win.mode === "bar"

    mask: win.barConcealed ? emptyMask : pillMask
    Region {
        id: pillMask
        item: pill
        radius: pill.radius
    }
    Region {
        id: emptyMask
    }

    // ── The pill ────────────────────────────────────────────
    ClippingRectangle {
        id: pill

        // Animated through plain properties (radius/color are aliases on ClippingRectangle).
        property real animRadius: win.targetRadius
        property color animColor: Theme.islandBg

        x: Math.round((win.width - pill.width) / 2)
        y: win.topMargin
        width: win.targetW
        height: win.targetH
        radius: pill.animRadius
        color: pill.animColor
        opacity: win.barConcealed ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }

        // The morph: an under-damped spring (≈ ζ 0.8, see Theme.qml → Motion) – the island is
        // the one physical object that may bounce a little. Interruptible: a new target
        // mid-flight continues from the current size and velocity. Reduce motion: no morph
        // animation, the pages only cross-fade.
        Behavior on width { enabled: !Theme.reduceMotion; IslandSpring {} }
        Behavior on height { enabled: !Theme.reduceMotion; IslandSpring {} }
        // Radius without overshoot (it must never exceed half the height).
        Behavior on animRadius { enabled: !Theme.reduceMotion; PanelSpring {} }
        Behavior on animColor { ColorAnimation { duration: Theme.animMs * 2 } }

        HoverHandler {
            id: pillHover
        }

        // Background click: dismiss a notification peek, collapse the player.
        MouseArea {
            anchors.fill: parent
            cursorShape: win.mode === "notif" || win.mode === "mediaFull" ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                if (win.mode === "notif") win.island.dismissNotif();
                else if (win.mode === "mediaFull") win.collapse();
            }
        }

        // ── Compact: the bar row ────────────────────────────
        IslandPage {
            id: barPage
            active: win.mode === "bar"
            pageWidth: win.barW
            pageHeight: win.barH

            BarRow {
                id: barRow
                anchors.fill: parent
                monitor: win.monitor
                availableWidth: win.maxPillW
                tier: win.tier
                zoneHovered: win.zonePointer
                live: barPage.active
                onZoneClicked: win.expandMedia()
            }
        }

        // ── Media, expanded card ────────────────────────────
        IslandPage {
            active: win.mode === "mediaFull"
            pageWidth: win.mediaW
            pageHeight: win.mediaH

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.padding + 6
                spacing: Theme.gap

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.padding + 2

                    AlbumArt {
                        Layout.preferredWidth: Theme.px(56)
                        Layout.preferredHeight: Theme.px(56)
                        // Concentric with the expanded pill (radius 28, inset ≈ 16).
                        radius: Theme.concentric(Theme.px(28), Theme.padding + 6)
                        source: Media.artUrl
                        glyphSize: Theme.fontSizeLarge + 8
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            Layout.fillWidth: true
                            text: Media.title
                            color: Theme.fg
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize + Theme.px(1)
                            font.weight: Font.DemiBold
                        }
                        Text {
                            Layout.fillWidth: true
                            text: Media.artist || (Media.active?.identity ?? "")
                            color: Theme.fgDim
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall + Theme.px(1)
                        }
                    }

                    EqBars {
                        Layout.alignment: Qt.AlignTop
                        playing: Media.playing && win.mode === "mediaFull"
                        maxHeight: 16
                    }
                }

                // Progress
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.gap
                    visible: Media.active?.positionSupported ?? false

                    Text {
                        text: Media.formatTime(Media.position)
                        color: Theme.fgDim
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeSmall - 1
                    }
                    Item {
                        Layout.fillWidth: true
                        implicitHeight: 12

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: 4
                            radius: 2
                            color: Theme.surface

                            Rectangle {
                                width: parent.width * Media.progress
                                height: parent.height
                                radius: parent.radius
                                color: Theme.fg
                                Behavior on width { NumberAnimation { duration: Theme.animMs } }
                            }
                        }
                        // Click to seek, when the player allows it.
                        MouseArea {
                            anchors.fill: parent
                            enabled: (Media.active?.canSeek ?? false) && Media.length > 0
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: mouse => {
                                Media.active.position = Math.max(0, Math.min(1, mouse.x / parent.width)) * Media.length;
                            }
                        }
                    }
                    Text {
                        text: Media.formatTime(Media.length)
                        color: Theme.fgDim
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeSmall - 1
                    }
                }

                // Controls
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Theme.padding * 2

                    IslandButton {
                        icon: "󰒮"
                        enabledAction: Media.active?.canGoPrevious ?? false
                        onClicked: Media.previous()
                    }
                    IslandButton {
                        icon: Media.playing ? "󰏤" : "󰐊"
                        size: 36
                        iconSize: Theme.fontSizeLarge + 4
                        enabledAction: Media.active?.canTogglePlaying ?? false
                        onClicked: Media.togglePlaying()
                    }
                    IslandButton {
                        icon: "󰒭"
                        enabledAction: Media.active?.canGoNext ?? false
                        onClicked: Media.next()
                    }
                }
            }
        }

        // ── Notification peek ───────────────────────────────
        IslandPage {
            active: win.mode === "notif"
            pageWidth: win.notifW
            pageHeight: win.notifH

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.padding + Theme.px(6)
                anchors.rightMargin: Theme.padding * 2
                spacing: Theme.padding + Theme.px(2)

                Item {
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: Theme.px(36)
                    Layout.preferredHeight: Theme.px(36)

                    Text {
                        anchors.centerIn: parent
                        visible: notifIcon.status !== Image.Ready
                        text: "󰂚"
                        color: Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeLarge + Theme.px(6)
                    }
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Theme.px(9)
                        color: "transparent"
                        visible: notifIcon.status === Image.Ready

                        Image {
                            id: notifIcon
                            anchors.fill: parent
                            source: win.island.notifIcon
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 72
                            sourceSize.height: 72
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Theme.px(1)

                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: win.island.notifAppName
                        color: Theme.fgDim
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall - 1
                        font.weight: Font.Medium
                        font.letterSpacing: Theme.tracking(Theme.fontSizeSmall - 1)
                    }
                    Text {
                        Layout.fillWidth: true
                        text: win.island.notifSummary
                        color: Theme.fg
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        textFormat: Text.PlainText
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.DemiBold
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: win.island.notifBody
                        color: Theme.fgDim
                        elide: Text.ElideRight
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        textFormat: Text.PlainText
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }
            }
        }

        // ── Volume / brightness peek ────────────────────────
        IslandPage {
            active: win.mode === "osd"
            pageWidth: win.osdW
            pageHeight: win.osdH

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.padding * 1.5
                anchors.rightMargin: Theme.padding * 1.5
                spacing: Theme.padding

                Text {
                    Layout.preferredWidth: 22
                    horizontalAlignment: Text.AlignHCenter
                    text: win.island.osdIcon
                    color: win.island.osdMuted ? Theme.fgDim : Theme.fg
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeLarge + 2
                }
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 6
                    radius: 3
                    color: Theme.surface

                    Rectangle {
                        width: parent.width * Math.max(0, Math.min(1, win.island.osdValue))
                        height: parent.height
                        radius: parent.radius
                        color: win.island.osdMuted ? Theme.fgDim : Theme.fg
                        Behavior on width { enabled: !Theme.reduceMotion; PanelSpring {} }
                    }
                }
                Text {
                    Layout.preferredWidth: Theme.px(28)
                    horizontalAlignment: Text.AlignRight
                    text: Math.round(win.island.osdValue * 100)
                    color: Theme.fg
                    font.family: Theme.fontMono
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }
    }
}
