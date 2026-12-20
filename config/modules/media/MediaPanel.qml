import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import Quickshell.Widgets
import "../../common"
import "../../services"

// Large media panel: spinning vinyl with a spectrum ring, track info, seek bar, transport,
// and below a divider the "Korektor" (cava spectrum) and "Tekst" (synced lyrics) tabs.
// Open/close: ShellState.mediaPanelOpen (bar's media section, `ipc call shell toggleMediaPanel`).
//
// Sits in the screen corner at the left end of the bar: above it when the bar is at the
// bottom (Settings.barPosition), below it when the bar is at the top. Grows out of that
// corner on open and shrinks back into it on close (springs; Theme.reduceMotion → fade).
// Closes on Escape, on a click outside the card, or by toggling again.
//
// Keys: Space/K play-pause · ←/→ (J/L) seek 5 s (Shift: 15 s) · ↑/↓ volume ·
//       N/P next/previous · Tab switch tab · S shuffle · R loop (lyrics tab: reload) ·
//       [ / ] lyrics earlier/later · O pick a .lrc file · M mute · Esc close
Scope {
    id: root

    function close(): void { ShellState.mediaPanelOpen = false }

    // Instantiate the Lyrics service at startup so its `lyrics` IPC target exists (it does
    // no lookups until the panel is open: Lyrics.consumers).
    readonly property var lyricsService: Lyrics

    // 0 = Korektor, 1 = Tekst. Remembered between openings.
    property int tab: 0

    // Monitor the panel opens on: the focused one at the moment it opens (no jumping later).
    property var panelScreen: null
    Connections {
        target: ShellState
        function onMediaPanelOpenChanged() {
            if (ShellState.mediaPanelOpen) root.panelScreen = ShellState.focusedScreen();
        }
    }

    function fmt(s: real): string {
        if (!(s > 0)) return "00:00";
        const t = Math.floor(s);
        const h = Math.floor(t / 3600), m = Math.floor((t % 3600) / 60), sec = t % 60;
        const p = n => (n < 10 ? "0" : "") + n;
        return (h > 0 ? h + ":" + p(m) : p(m)) + ":" + p(sec);
    }

    Presence {
        id: presence
        open: ShellState.mediaPanelOpen
    }

    LazyLoader {
        active: presence.active

        PanelWindow {
            id: win
            screen: root.panelScreen
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-media"
            WlrLayershell.layer: WlrLayer.Overlay
            // Keyboard while open; released while a file dialog is up and during the exit.
            WlrLayershell.keyboardFocus: win.shown && !win.picking ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            // Open: the whole screen takes input (a click outside closes). File dialog up:
            // only the card (the dialog must be clickable). Closing: nothing.
            mask: !win.shown ? passThrough : win.picking ? cardOnly : null
            Region { id: passThrough }
            Region { id: cardOnly; item: card }

            property bool ready: false
            readonly property bool shown: win.ready && ShellState.mediaPanelOpen
            property bool picking: false
            property bool pathField: false

            Component.onCompleted: {
                win.ready = true;
                Cava.acquire();
                Lyrics.acquire();
                Media.acquirePrecision();
            }
            Component.onDestruction: {
                Cava.release();
                Lyrics.release();
                Media.releasePrecision();
            }
            onShownChanged: if (win.shown) keys.forceActiveFocus()

            // ── Geometry ────────────────────────────────────
            readonly property bool barBottom: Settings.barPosition === "bottom"
            readonly property int barExtent: ShellState.barHidden ? 0 : Theme.islandBottom
            readonly property int side: Theme.px(12)
            readonly property int pad: Theme.px(18)
            readonly property int cardW: Math.round(Math.min(Theme.px(640), win.width - win.side * 2))
            // Narrow screens (portrait monitors, small windows): vinyl above the info.
            readonly property bool stacked: win.cardW < Theme.px(520)
            readonly property int vinylSize: win.stacked
                ? Math.round(Math.min(win.cardW - win.pad * 2, Theme.px(230)))
                : Math.round(Math.max(Theme.px(150), Math.min(Theme.px(214), win.cardW * 0.34)))
            readonly property int availH: win.height - win.barExtent - Theme.gap * 2 - Theme.px(12)
            readonly property bool hasPlayer: Media.hasPlayer
            readonly property int innerRadius: Theme.concentric(Theme.radiusLarge, win.pad)

            // Click outside → close (no visible scrim: the panel is a light popover).
            MouseArea {
                anchors.fill: parent
                enabled: win.shown && !win.picking
                onClicked: root.close()
            }

            // ── Card ────────────────────────────────────────
            Item {
                id: card
                width: win.cardW
                x: win.side
                y: win.barBottom ? win.height - win.barExtent - Theme.gap - height : win.barExtent + Theme.gap

                readonly property int fixedH: win.pad * 2 + top.implicitHeight
                    + (win.hasPlayer ? Theme.px(14) * 2 + 1 + tabBar.implicitHeight + Theme.px(12) + (win.pathField ? pathRow.implicitHeight + Theme.px(10) : 0) : 0)
                readonly property int tabH: Math.round(Math.max(Theme.px(96), Math.min(Theme.px(200), win.availH - card.fixedH)))
                height: Math.min(win.availH, card.fixedH + (win.hasPlayer ? card.tabH : 0))
                Behavior on height { enabled: !Theme.reduceMotion && win.shown; PanelSpring {} }

                // Enter / exit: grow out of the bar's corner.
                readonly property real originY: win.barBottom ? card.height : 0
                property real presenceScale: win.shown ? 1 : (Theme.reduceMotion ? 1 : 0.9)
                property real presenceOffset: win.shown || Theme.reduceMotion ? 0 : (win.barBottom ? Theme.px(16) : -Theme.px(16))
                Behavior on presenceScale { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.001 } }
                Behavior on presenceOffset { enabled: !Theme.reduceMotion; PanelSpring {} }
                opacity: win.shown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: win.shown ? Theme.fadeInMs : Theme.fadeOutMs; easing.type: Easing.OutCubic } }
                transform: [
                    Scale { origin.x: 0; origin.y: card.originY; xScale: card.presenceScale; yScale: card.presenceScale },
                    Translate { y: card.presenceOffset }
                ]

                GlassPanel {
                    anchors.fill: parent
                    radius: Theme.radiusLarge

                    // Album colours washed through the glass.
                    ClippingRectangle {
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: Theme.radiusLarge - 1
                        color: "transparent"
                        Loader {
                            anchors.fill: parent
                            active: win.hasPlayer && !Theme.reduceTransparency
                            source: Qt.resolvedUrl("ArtBackdrop.qml")
                            onLoaded: item.source = Qt.binding(() => Media.artUrl)
                        }
                        // Accent tint from the bar's corner.
                        Rectangle {
                            anchors.fill: parent
                            gradient: Gradient {
                                GradientStop { position: win.barBottom ? 1 : 0; color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.07) }
                                GradientStop { position: win.barBottom ? 0 : 1; color: "transparent" }
                            }
                        }
                    }
                }

                // Swallow clicks so they don't close the panel.
                MouseArea { anchors.fill: parent; onWheel: w => w.accepted = true }

                // Keyboard
                Item {
                    id: keys
                    focus: true
                    Keys.onPressed: e => {
                        const shift = (e.modifiers & Qt.ShiftModifier) !== 0;
                        switch (e.key) {
                        case Qt.Key_Escape: root.close(); break;
                        case Qt.Key_Space: case Qt.Key_K: case Qt.Key_MediaPlay: Media.togglePlaying(); break;
                        case Qt.Key_Left: case Qt.Key_J: Media.seekBy(shift ? -15 : -5); break;
                        case Qt.Key_Right: case Qt.Key_L: Media.seekBy(shift ? 15 : 5); break;
                        case Qt.Key_Up: Audio.changeVolume(0.05); break;
                        case Qt.Key_Down: Audio.changeVolume(-0.05); break;
                        case Qt.Key_M: Audio.toggleMute(); break;
                        case Qt.Key_N: Media.next(); break;
                        case Qt.Key_P: Media.previous(); break;
                        case Qt.Key_Tab: case Qt.Key_Backtab: root.tab = 1 - root.tab; break;
                        case Qt.Key_1: root.tab = 0; break;
                        case Qt.Key_2: root.tab = 1; break;
                        case Qt.Key_S: win.toggleShuffle(); break;
                        case Qt.Key_R:
                            if (root.tab === 1) Lyrics.refresh(true); else win.cycleLoop();
                            break;
                        case Qt.Key_BracketLeft: Lyrics.nudge(-0.25); offsetBadge.flash(); break;
                        case Qt.Key_BracketRight: Lyrics.nudge(0.25); offsetBadge.flash(); break;
                        case Qt.Key_O: win.pickFile(); break;
                        default: return;
                        }
                        e.accepted = true;
                    }
                }

                ColumnLayout {
                    id: content
                    anchors.fill: parent
                    anchors.margins: win.pad
                    spacing: 0

                    // ── Top: vinyl + info ──
                    GridLayout {
                        id: top
                        Layout.fillWidth: true
                        columns: win.stacked ? 1 : 2
                        columnSpacing: win.pad + Theme.px(4)
                        rowSpacing: Theme.px(14)

                        Vinyl {
                            Layout.preferredWidth: win.vinylSize
                            Layout.preferredHeight: win.vinylSize
                            Layout.alignment: win.stacked ? Qt.AlignHCenter : (Qt.AlignLeft | Qt.AlignVCenter)
                            art: Media.artUrl
                            playing: Media.playing
                            running: win.shown
                            levels: Cava.values
                            showRing: win.hasPlayer && Cava.available && Settings.visualizerEnabled
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: Theme.px(6)

                            // Status line
                            RowLayout {
                                spacing: Theme.px(6)
                                Rectangle {
                                    implicitWidth: Theme.px(6)
                                    implicitHeight: Theme.px(6)
                                    radius: width / 2
                                    color: Media.playing ? Theme.good : Theme.fgDim
                                    Behavior on color { ColorAnimation { duration: Theme.animMs } }
                                }
                                Text {
                                    text: !win.hasPlayer ? "ODTWARZACZ" : Media.playing ? "TERAZ ODTWARZANE" : "WSTRZYMANO"
                                    color: Theme.fgDim
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontPx(10)
                                    font.weight: Font.DemiBold
                                    font.letterSpacing: Theme.px(10) * 0.12
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: win.hasPlayer ? Media.title : "Nic nie gra"
                                color: Theme.fg
                                font.family: Theme.fontMono
                                font.pixelSize: win.stacked ? Theme.fontPx(20) : Theme.fontPx(23)
                                font.weight: Font.Bold
                                font.letterSpacing: Theme.tracking(win.stacked ? Theme.fontPx(20) : Theme.px(23))
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                lineHeight: 1.05
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: win.hasPlayer
                                    ? (Media.artist !== "" ? "Wykonawca: " + Media.artist : "")
                                    : "Włącz muzykę w Spotify, przeglądarce lub mpv – tu pojawi się sterowanie."
                                color: win.hasPlayer ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.78) : Theme.fgDim
                                font.family: win.hasPlayer ? Theme.fontMono : Theme.font
                                font.pixelSize: Theme.fontSize
                                wrapMode: win.hasPlayer ? Text.NoWrap : Text.WordWrap
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                visible: win.hasPlayer && Media.album !== ""
                                text: Media.album
                                color: Theme.fgDim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSizeSmall
                                elide: Text.ElideRight
                            }

                            Flow {
                                Layout.fillWidth: true
                                Layout.topMargin: Theme.px(2)
                                visible: win.hasPlayer
                                spacing: Theme.px(6)
                                Chip {
                                    icon: Audio.muted ? "󰖁" : "󰓃"
                                    text: Audio.sink ? (Audio.sink.nickname || Audio.sink.description || Audio.sink.name || "Wyjście audio") : "Brak wyjścia"
                                    maxWidth: Math.max(Theme.px(120), parent.width * 0.6)
                                }
                                Chip {
                                    visible: Media.identity !== ""
                                    icon: "󰐊"
                                    text: "Przez " + Media.identity
                                    // Click: bring the player's window forward (if it supports Raise).
                                    interactive: Media.active?.canRaise ?? false
                                    onClicked: { if (Media.active) Media.active.raise(); root.close() }
                                }
                            }

                            // Seek
                            SeekBar {
                                id: seek
                                Layout.fillWidth: true
                                Layout.topMargin: Theme.px(6)
                                visible: win.hasPlayer
                                position: Media.position
                                length: Media.length
                                canSeek: Media.canSeek
                                onSeeked: s => Media.setPosition(s)
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                visible: win.hasPlayer
                                Text {
                                    text: root.fmt(seek.displayPosition)
                                    color: seek.dragging ? Theme.accent : Theme.fgDim
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontSizeSmall
                                }
                                Item { Layout.fillWidth: true }
                                // Click: total ↔ remaining time.
                                Text {
                                    property bool remaining: false
                                    text: Media.length > 0 ? (remaining ? "-" + root.fmt(Media.length - seek.displayPosition) : root.fmt(Media.length)) : "--:--"
                                    color: Theme.fgDim
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontSizeSmall
                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -Theme.px(4)
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: parent.remaining = !parent.remaining
                                    }
                                }
                            }

                            // Transport
                            RowLayout {
                                Layout.alignment: win.stacked ? Qt.AlignHCenter : Qt.AlignLeft
                                Layout.topMargin: Theme.px(2)
                                spacing: Theme.px(8)
                                enabled: win.hasPlayer

                                MediaButton {
                                    visible: Media.active?.shuffleSupported ?? false
                                    icon: "󰒟"
                                    size: Theme.px(34)
                                    on: Media.active?.shuffle ?? false
                                    onClicked: win.toggleShuffle()
                                }
                                MediaButton {
                                    icon: "󰒮"
                                    size: Theme.px(40)
                                    enabled: Media.canGoPrevious
                                    onClicked: Media.previous()
                                }
                                MediaButton {
                                    icon: Media.playing ? "󰏤" : "󰐊"
                                    primary: true
                                    size: Theme.px(50)
                                    iconSize: Theme.px(24)
                                    onClicked: Media.togglePlaying()
                                }
                                MediaButton {
                                    icon: "󰒭"
                                    size: Theme.px(40)
                                    enabled: Media.canGoNext
                                    onClicked: Media.next()
                                }
                                MediaButton {
                                    visible: Media.active?.loopSupported ?? false
                                    readonly property int loop: Media.active?.loopState ?? 0
                                    icon: loop === MprisLoopState.Track ? "󰑘" : "󰑖"
                                    size: Theme.px(34)
                                    on: loop !== MprisLoopState.None
                                    onClicked: win.cycleLoop()
                                }
                            }
                        }
                    }

                    // ── Divider ──
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.px(14)
                        Layout.bottomMargin: Theme.px(14)
                        visible: win.hasPlayer
                        implicitHeight: 1
                        color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08)
                    }

                    // ── Tab bar ──
                    RowLayout {
                        id: tabBar
                        Layout.fillWidth: true
                        visible: win.hasPlayer
                        spacing: Theme.px(8)

                        // Segmented control with a sliding thumb.
                        Rectangle {
                            id: seg
                            readonly property var labels: ["Korektor", "Tekst"]
                            readonly property var icons: ["󰺢", "󰎈"]
                            readonly property real segW: Math.max(Theme.px(96), Math.max(m0.advanceWidth, m1.advanceWidth) + Theme.px(40))
                            implicitWidth: segW * 2 + Theme.px(6)
                            implicitHeight: Theme.px(32)
                            radius: height / 2
                            color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.07)

                            TextMetrics { id: m0; font.family: Theme.font; font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1); font.weight: Font.DemiBold; text: seg.labels[0] }
                            TextMetrics { id: m1; font: m0.font; text: seg.labels[1] }

                            Rectangle {
                                y: Theme.px(3)
                                x: Theme.px(3) + root.tab * seg.segW
                                Behavior on x { enabled: !Theme.reduceMotion; PanelSpring {} }
                                width: seg.segW
                                height: parent.height - Theme.px(6)
                                radius: height / 2
                                color: Theme.surfaceHi
                                border.width: 1
                                border.color: Theme.glassEdge
                            }

                            Row {
                                x: Theme.px(3)
                                anchors.verticalCenter: parent.verticalCenter
                                Repeater {
                                    model: 2
                                    Item {
                                        required property int index
                                        width: seg.segW
                                        height: seg.height - Theme.px(6)
                                        Row {
                                            anchors.centerIn: parent
                                            spacing: Theme.px(6)
                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: seg.icons[index]
                                                color: root.tab === index ? Theme.accent : Theme.fgDim
                                                font.family: Theme.fontMono
                                                font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                                            }
                                            Text {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: seg.labels[index]
                                                color: root.tab === index ? Theme.fg : Theme.fgDim
                                                font: m0.font
                                                Behavior on color { ColorAnimation { duration: Theme.animMs } }
                                            }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.tab = index
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // Lyrics source (LRCLIB / local file / cache)
                        Text {
                            visible: root.tab === 1 && Lyrics.status === "ready" && !win.stacked
                            text: ({ lrclib: "LRCLIB", cache: "z pamięci", local: "plik lokalny", file: "wybrany plik" })[Lyrics.source] ?? ""
                            color: Theme.fgDim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontPx(10)
                        }

                        // "Wybierz plik lokalny" (icon only on narrow cards)
                        Rectangle {
                            id: pickBtn
                            readonly property bool compact: win.cardW < Theme.px(440)
                            implicitHeight: Theme.px(32)
                            implicitWidth: compact ? implicitHeight : pickRow.implicitWidth + Theme.px(26)
                            radius: height / 2
                            color: pickMouse.containsMouse ? Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.12) : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.07)
                            border.width: 1
                            border.color: Theme.glassEdge
                            scale: pickMouse.pressed ? Theme.pressScale : 1
                            Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }
                            Behavior on color { ColorAnimation { duration: Theme.animMs } }
                            Row {
                                id: pickRow
                                anchors.centerIn: parent
                                spacing: Theme.px(6)
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: win.picking ? "󰑓" : "󰈔"
                                    color: Theme.accent
                                    font.family: Theme.fontMono
                                    font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(2)
                                }
                                Text {
                                    visible: !pickBtn.compact
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Wybierz plik lokalny"
                                    color: Theme.fg
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                                    font.weight: Font.Medium
                                }
                            }
                            MouseArea {
                                id: pickMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.pickFile()
                            }
                        }
                    }

                    // Path field: when neither zenity nor kdialog is installed.
                    Rectangle {
                        id: pathRow
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.px(10)
                        visible: win.hasPlayer && win.pathField
                        implicitHeight: Theme.px(34)
                        radius: win.innerRadius
                        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.7)

                        TextInput {
                            id: pathInput
                            anchors.fill: parent
                            anchors.leftMargin: Theme.px(12)
                            anchors.rightMargin: Theme.px(12)
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.fg
                            selectionColor: Theme.accent
                            selectedTextColor: Theme.bg
                            font.family: Theme.fontMono
                            font.pixelSize: Theme.fontSizeSmall + Theme.fontPx(1)
                            clip: true
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: pathInput.text === ""
                                text: "Ścieżka do pliku .lrc, np. ~/Music/Lyrics/utwór.lrc – Enter"
                                color: Theme.fgDim
                                font: pathInput.font
                                elide: Text.ElideRight
                                width: parent.width
                            }
                            Keys.onPressed: e => {
                                if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                                    if (pathInput.text.trim() !== "") {
                                        Lyrics.loadFile(pathInput.text);
                                        root.tab = 1;
                                    }
                                    win.pathField = false;
                                    keys.forceActiveFocus();
                                    e.accepted = true;
                                } else if (e.key === Qt.Key_Escape) {
                                    win.pathField = false;
                                    keys.forceActiveFocus();
                                    e.accepted = true;
                                }
                            }
                        }
                    }

                    // ── Tab content ──
                    Item {
                        Layout.fillWidth: true
                        Layout.topMargin: Theme.px(12)
                        Layout.preferredHeight: card.tabH
                        Layout.fillHeight: true
                        visible: win.hasPlayer

                        Spectrum {
                            anchors.fill: parent
                            opacity: root.tab === 0 ? 1 : 0
                            visible: opacity > 0.01
                            Behavior on opacity { NumberAnimation { duration: Theme.animMs + 60; easing.type: Easing.OutCubic } }
                        }
                        LyricsView {
                            anchors.fill: parent
                            opacity: root.tab === 1 ? 1 : 0
                            visible: opacity > 0.01
                            Behavior on opacity { NumberAnimation { duration: Theme.animMs + 60; easing.type: Easing.OutCubic } }
                        }

                        // "Tekst +0,25 s" after [ / ]
                        Rectangle {
                            id: offsetBadge
                            anchors.top: parent.top
                            anchors.right: parent.right
                            implicitWidth: badgeText.implicitWidth + Theme.px(16)
                            implicitHeight: Theme.px(24)
                            radius: height / 2
                            color: Theme.surfaceHi
                            opacity: badgeTimer.running ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.animMs } }
                            function flash(): void { root.tab = 1; badgeTimer.restart() }
                            Timer { id: badgeTimer; interval: 1600 }
                            Text {
                                id: badgeText
                                anchors.centerIn: parent
                                text: "Tekst " + (Lyrics.offset > 0 ? "+" : "") + Lyrics.offset.toFixed(2).replace(".", ",") + " s"
                                color: Theme.fg
                                font.family: Theme.fontMono
                                font.pixelSize: Theme.fontSizeSmall
                            }
                        }
                    }
                }
            }

            // ── Actions ─────────────────────────────────────
            function toggleShuffle(): void {
                const p = Media.active;
                if (p && p.shuffleSupported && p.canControl) p.shuffle = !p.shuffle;
            }
            function cycleLoop(): void {
                const p = Media.active;
                if (!p || !p.loopSupported || !p.canControl) return;
                p.loopState = p.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                            : p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track
                            : MprisLoopState.None;
            }
            function pickFile(): void {
                if (!win.hasPlayer || picker.running) return;
                win.picking = true;
                picker.running = true;
            }

            // File dialog: zenity, else kdialog; exit 127 = none installed → path field.
            Process {
                id: picker
                command: ["sh", "-c",
                    "d=\"$1\"; [ -d \"$d\" ] || d=\"$HOME/Music\"; [ -d \"$d\" ] || d=\"$HOME\"; "
                    + "if command -v zenity >/dev/null 2>&1; then exec zenity --file-selection --title=\"Wybierz plik z tekstem\" --filename=\"$d/\" "
                    + "--file-filter=\"Teksty (lrc, txt) | *.lrc *.LRC *.txt\" --file-filter=\"Wszystkie pliki | *\"; "
                    + "elif command -v kdialog >/dev/null 2>&1; then exec kdialog --title \"Wybierz plik z tekstem\" --getopenfilename \"$d\" \"*.lrc *.LRC *.txt|Teksty\"; "
                    + "else exit 127; fi",
                    "sh", Lyrics.lyricsDirs[0]]
                stdout: StdioCollector {
                    onStreamFinished: {
                        const p = text.trim();
                        if (p !== "") {
                            Lyrics.loadFile(p);
                            root.tab = 1;
                        }
                    }
                }
                onExited: code => {
                    win.picking = false;
                    if (code === 127) {
                        win.pathField = true;
                        pathInput.forceActiveFocus();
                    } else {
                        keys.forceActiveFocus();
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "mediaPanel"
        function toggle(): void { const v = !ShellState.mediaPanelOpen; ShellState.closeAll(); ShellState.mediaPanelOpen = v }
        function open(): void { ShellState.closeAll(); ShellState.mediaPanelOpen = true }
        function close(): void { ShellState.mediaPanelOpen = false }
        function showLyrics(): void { root.tab = 1; if (!ShellState.mediaPanelOpen) { ShellState.closeAll(); ShellState.mediaPanelOpen = true } }
        function showEqualizer(): void { root.tab = 0; if (!ShellState.mediaPanelOpen) { ShellState.closeAll(); ShellState.mediaPanelOpen = true } }
    }
}
