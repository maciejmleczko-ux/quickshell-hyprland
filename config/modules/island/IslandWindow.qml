import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import "../../common"
import "../../services"

// One bar window (Island.qml creates one per screen). Two styles (Settings.barStyle):
//
//   "flat"   a full-width, edge-to-edge near-black bar (Theme.islandBg):
//            BarLeft · BarCentre · BarRight. The centre (clock / timer / weather) is the
//            Dynamic Island: a region of the bar that morphs into the media card, the
//            weather card, the notification peek or the volume/brightness peek, growing
//            away from the screen edge over the windows (the exclusive zone stays the bar).
//   "island" (default) the floating black pill with the whole bar row (BarRow) that morphs.
//
// Settings.barPosition "top" | "bottom": which screen edge the bar sits on; the island
// always grows away from that edge.
//
// The window spans the screen width and is tall enough for the biggest state, but is
// transparent and only the bar / pill take input (mask). It reserves just the compact
// bar's height (exclusiveZone).
PanelWindow {
    id: win

    required property var island

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(win.screen)
    // Peeks (notification / OSD) only on the focused monitor.
    readonly property bool peeksHere: Quickshell.screens.length <= 1 || (win.monitor?.focused ?? false)

    // ── Style ───────────────────────────────────────────────
    readonly property bool flat: (Settings.barStyle ?? "island") === "flat"
    readonly property bool bottom: Settings.barPosition === "bottom"

    // ── Geometry ────────────────────────────────────────────
    // Gap between the screen edge and the bar (floating pill only).
    readonly property int edgeMargin: win.flat ? 0 : Theme.islandTop
    readonly property int sideMargin: 12
    readonly property int barH: Theme.barHeight
    // Flat bar: the island pill reaches this far past the screen edge, so the corners on
    // that side are hidden and the card looks attached to the bar (concave-free notch).
    readonly property int edgeExt: win.flat ? Theme.px(32) : 0
    readonly property int screenW: win.width > 0 ? win.width : (win.screen?.width ?? 1920)
    // Widest the pill may get on this screen (every state is clamped to it).
    readonly property int maxPillW: Math.max(160, win.screenW - win.sideMargin * 2)

    // ── Responsive tier ─────────────────────────────────────
    // From this screen's logical width (after Hyprland scale and rotation, so a 1080p
    // monitor with `transform, 1` is 1080 wide), divided by Theme.uiScale:
    //   3 full     ≥ 1600        everything (media title, SSID, Bluetooth device, labels)
    //   2 medium   1100 – 1599   shorter titles, Wi-Fi / Bluetooth pills icon-only,
    //                            tray with more than 6 icons → overflow button
    //   1 compact   760 – 1099   no window/media title (cover + play only), volume icon only,
    //                            tray → overflow popup, small dots, weather "9°".
    //                            Portrait monitors stay compact up to 1279.
    //   0 minimal   < 760        launcher · dots · clock (no seconds) · volume icon · power
    readonly property real tierWidth: win.screenW / Theme.uiScale
    readonly property bool portrait: (win.screen?.height ?? 0) > win.screenW
    readonly property int tier: win.tierWidth >= 1600 ? 3
                              : win.tierWidth >= (win.portrait ? 1280 : 1100) ? 2
                              : win.tierWidth >= 760 ? 1 : 0

    // Flat bar: horizontal padding of the bar and of the island region around the centre.
    readonly property int flatPad: Theme.px(8)
    readonly property int centrePad: Theme.px(12)
    readonly property int flatGap: Theme.px(14)
    readonly property int flatPillW: Math.ceil(barCentreLoader.item?.implicitWidth ?? 0) + win.centrePad * 2
    // Width of the compact state of the pill.
    readonly property int barW: win.flat ? win.flatPillW : Math.min(win.maxPillW, Math.ceil(barRowLoader.item?.implicitWidth ?? win.barH))
    // Expanded states keep the bar's width when it is in their comfortable range,
    // otherwise they narrow/widen to it while growing.
    readonly property int mediaW: win.fitW(win.barW, Theme.px(380), Theme.px(520))
    readonly property int mediaH: Theme.px(156)
    readonly property int weatherW: win.fitW(win.barW, Theme.px(340), Theme.px(440))
    readonly property int weatherH: Theme.px(148)
    readonly property int notifW: win.fitW(win.barW, Theme.px(360), Theme.px(520))
    readonly property int notifH: Theme.px(84)
    readonly property int osdW: win.fitW(win.barW, Theme.px(300), Theme.px(420))
    readonly property int osdH: Theme.px(46)
    // First-run greeting ("Cześć, …!", ShellState.welcomeGreeting – modules/welcome).
    readonly property int greetW: win.fitW(win.barW, Theme.px(380), Theme.px(480))
    readonly property int greetH: Theme.px(74)
    readonly property int maxH: Math.max(win.mediaH, win.weatherH, win.notifH, win.osdH, win.greetH)
    // Room past the largest state for the springy overshoot.
    readonly property int slack: 24

    function fitW(w: int, lo: int, hi: int): int {
        return Math.min(win.maxPillW, Math.max(lo, Math.min(hi, w)));
    }

    // ── State ───────────────────────────────────────────────
    readonly property bool pillHovered: pillHover.hovered
    // Pointer over the clock (+ media chip) of the compact bar.
    readonly property bool zonePointer: win.mode === "bar" && pillHover.hovered && win.inZoneAt(pillHover.point.position.x)
    // Hovering it expands the media player (if there is one)...
    readonly property bool zoneEngaged: win.zonePointer && Media.hasPlayer && !win.hoverSuppressed
    // ...except right after it was collapsed by a click, until the pointer leaves the zone.
    property bool hoverSuppressed: false
    // Expanded by hover; stays true while the pointer is on the expanded pill.
    property bool hoverHeld: false
    // Expanded by a click.
    property bool pinned: false
    readonly property bool expanded: win.hoverHeld || win.pinned
    // Which card an expansion shows: "media" | "weather".
    property string expandedPage: "media"

    // Priority: osd peek > notification peek > expanded card > compact bar.
    readonly property string mode: {
        if (ShellState.welcomeGreeting && win.peeksHere) return "greet";
        if (win.island.osdShown && win.peeksHere) return "osd";
        if (win.island.notifShown && win.peeksHere) return "notif";
        if (win.expanded && win.expandedPage === "media" && Media.hasPlayer) return "mediaFull";
        if (win.expanded && win.expandedPage === "weather" && Weather.ok) return "weather";
        return "bar";
    }

    readonly property int targetW: {
        switch (win.mode) {
        case "greet": return win.greetW;
        case "osd": return win.osdW;
        case "notif": return win.notifW;
        case "mediaFull": return win.mediaW;
        case "weather": return win.weatherW;
        default: return win.barW;
        }
    }
    readonly property int targetH: {
        switch (win.mode) {
        case "greet": return win.greetH;
        case "osd": return win.osdH;
        case "notif": return win.notifH;
        case "mediaFull": return win.mediaH;
        case "weather": return win.weatherH;
        default: return win.barH;
        }
    }
    readonly property real targetRadius: win.mode === "bar"
        ? (win.flat ? Theme.px(10) : win.barH / 2)
        : Math.min(win.targetH / 2, Theme.px(28))

    // Pill x (pointer position) → over the clock zone of the compact bar?
    function inZoneAt(px: real): bool {
        const l = win.flat ? barCentreLoader : barRowLoader;
        return l.item ? l.item.inZone(px - barPage.x - l.x) : false;
    }

    onZonePointerChanged: if (!win.zonePointer) win.hoverSuppressed = false
    onZoneEngagedChanged: win.zoneEngaged ? enterTimer.restart() : enterTimer.stop()
    onPillHoveredChanged: {
        if (win.pillHovered) leaveTimer.stop();
        else if (win.expanded) leaveTimer.restart();
    }
    onModeChanged: {
        // A click-collapse with the pointer already off the zone must not block the next hover.
        if (win.mode === "bar") Qt.callLater(() => { if (!win.zonePointer) win.hoverSuppressed = false; });
    }

    function expand(page: string): void {
        if (page === "media" && !Media.hasPlayer) return;
        if (page === "weather" && !Weather.ok) return;
        enterTimer.stop();
        leaveTimer.stop();
        win.expandedPage = page;
        win.pinned = true;
        win.hoverHeld = true;
    }
    function expandMedia(): void { win.expand("media") }
    function toggle(page: string): void {
        if ((page === "media" && win.mode === "mediaFull") || (page === "weather" && win.mode === "weather")) win.collapse();
        else win.expand(page);
    }
    // SUPER+I (qs -c hyprshell ipc call island toggle): only the focused monitor reacts.
    Connections {
        target: ShellState
        function onIslandToggleRequested(): void { if (win.peeksHere) win.toggle("media") }
    }
    // qs -c hyprshell ipc call weather toggle
    Connections {
        target: Weather
        function onCardToggleRequested(): void { if (win.peeksHere) win.toggle("weather") }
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
        onTriggered: if (win.zoneEngaged) {
            leaveTimer.stop();
            win.expandedPage = "media";
            win.hoverHeld = true;
        }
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
        top: !win.bottom
        bottom: win.bottom
        left: true
        right: true
    }
    // Reserve only the compact bar (setting exclusiveZone switches exclusionMode to Normal).
    // SUPER+SHIFT+B (ShellState.barHidden) hides the compact bar and frees its space.
    exclusiveZone: ShellState.barHidden ? 0 : win.barH + win.edgeMargin
    color: "transparent"
    // Hide over fullscreen windows.
    visible: !(win.monitor?.activeWorkspace?.hasFullscreen ?? false)

    WlrLayershell.namespace: "hyprshell-island"
    // Top: above normal windows; launcher / power menu / pickers / popups are Overlay, so they stay above.
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    implicitHeight: win.edgeMargin + win.maxH + win.slack

    // Compact bar hidden (ShellState.barHidden): nothing drawn, nothing takes input.
    readonly property bool barConcealed: ShellState.barHidden && win.mode === "bar"

    mask: win.barConcealed ? emptyMask
        : (win.flat && !ShellState.barHidden) ? flatMask : pillMask
    Region {
        id: pillMask
        item: pill
        radius: pill.radius
    }
    Region {
        id: flatMask
        item: flatBar
        Region {
            item: pill
            radius: pill.radius
        }
    }
    Region {
        id: emptyMask
    }

    // ── Flat bar (full width) ───────────────────────────────
    Rectangle {
        id: flatBar
        visible: win.flat
        x: 0
        y: win.bottom ? win.height - win.barH : 0
        width: win.width
        height: win.barH
        color: Theme.islandBg
        opacity: ShellState.barHidden ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Theme.animMs } }

        // Hairline on the edge facing the windows.
        Rectangle {
            width: parent.width
            height: 1
            y: win.bottom ? 0 : parent.height - 1
            color: Theme.glassEdge
        }

        // Side groups (loaded only in the flat style – no second tray / nmcli poller).
        Loader {
            anchors.fill: parent
            active: win.flat
            sourceComponent: Component {
                Item {
                    BarLeft {
                        anchors.left: parent.left
                        anchors.leftMargin: win.flatPad
                        anchors.verticalCenter: parent.verticalCenter
                        monitor: win.monitor
                        tier: win.tier
                        showMedia: true
                        budget: (win.screenW - win.flatPillW) / 2 - win.flatPad - win.flatGap
                    }
                    BarRight {
                        anchors.right: parent.right
                        anchors.rightMargin: win.flatPad
                        anchors.verticalCenter: parent.verticalCenter
                        tier: win.tier
                    }
                }
            }
        }
    }

    // ── The pill (floating island, or the island region of the flat bar) ─────────
    ClippingRectangle {
        id: pill

        // Animated through plain properties (radius/color are aliases on ClippingRectangle).
        property real animRadius: win.targetRadius
        property color animColor: Theme.islandBg

        x: Math.round((win.width - pill.width) / 2)
        y: win.bottom ? win.height - win.edgeMargin - pill.height + win.edgeExt
                      : win.edgeMargin - win.edgeExt
        width: win.targetW
        height: win.targetH + win.edgeExt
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

        // Background click: dismiss a notification peek, collapse a card.
        MouseArea {
            anchors.fill: parent
            cursorShape: win.mode === "bar" || win.mode === "osd" ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: {
                if (win.mode === "notif") win.island.dismissNotif();
                else if (win.mode === "mediaFull" || win.mode === "weather") win.collapse();
            }
        }

        // ── Compact: the bar row (island) / the centre of the flat bar ──────
        IslandPage {
            id: barPage
            active: win.mode === "bar"
            pageWidth: win.barW
            pageHeight: win.barH
            fromBottom: win.bottom
            inset: win.edgeExt

            Loader {
                id: barRowLoader
                anchors.fill: parent
                active: !win.flat
                sourceComponent: Component {
                    BarRow {
                        monitor: win.monitor
                        availableWidth: win.maxPillW
                        tier: win.tier
                        zoneHovered: win.zonePointer
                        live: barPage.active
                        onZoneClicked: win.expandMedia()
                        onWeatherClicked: win.toggle("weather")
                    }
                }
            }
            Loader {
                id: barCentreLoader
                anchors.centerIn: parent
                active: win.flat
                sourceComponent: Component {
                    BarCentre {
                        tier: win.tier
                        zoneHovered: win.zonePointer
                        live: barPage.active
                        onZoneClicked: win.expandMedia()
                        onWeatherClicked: win.toggle("weather")
                    }
                }
            }
        }

        // ── Weather card ────────────────────────────────────
        IslandPage {
            active: win.mode === "weather"
            pageWidth: win.weatherW
            pageHeight: win.weatherH
            fromBottom: win.bottom
            inset: win.edgeExt

            WeatherCard {
                anchors.fill: parent
            }
        }

        // ── Media, expanded card ────────────────────────────
        IslandPage {
            fromBottom: win.bottom
            inset: win.edgeExt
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
                            font.pixelSize: Theme.fontSize + Theme.fontPx(1)
                            font.weight: Font.DemiBold
                        }
                        Text {
                            Layout.fillWidth: true
                            text: Media.artist || (Media.active?.identity ?? "")
                            color: Theme.fgDim
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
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
            fromBottom: win.bottom
            inset: win.edgeExt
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
                        font.pixelSize: Theme.fontSizeLarge + Theme.fontPx(6)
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

        // ── First-run greeting ──────────────────────────────
        IslandPage {
            fromBottom: win.bottom
            inset: win.edgeExt
            active: win.mode === "greet"
            pageWidth: win.greetW
            pageHeight: win.greetH

            Row {
                anchors.centerIn: parent
                spacing: Theme.px(14)
                Logo {
                    anchors.verticalCenter: parent.verticalCenter
                    size: Theme.px(40)
                    wordmark: false
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.px(1)
                    Text {
                        text: "Cześć" + (Welcome.firstName !== "" ? ", " + Welcome.firstName : "") + "!"
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeLarge + Theme.fontPx(3)
                        font.weight: Font.Bold
                    }
                    Text {
                        text: "Witaj w " + Theme.shellName
                        color: Theme.fgDim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }
                }
            }
        }

        // ── Volume / brightness peek ────────────────────────
        IslandPage {
            fromBottom: win.bottom
            inset: win.edgeExt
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
