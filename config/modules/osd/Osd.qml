import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../common"
import "../../services"

// Volume / brightness on-screen display (bottom-centre pill).
// Hyprland binds:  qs -c hyprshell ipc call media volumeUp   (etc.)
Scope {
    id: root

    property string mode: "volume" // "volume" | "brightness"
    property bool shown: false
    // Ignore the value changes that happen while services start up.
    property bool armed: false

    readonly property real step: 0.05
    readonly property real value: root.mode === "volume" ? Audio.volume : Brightness.brightness
    readonly property bool muted: root.mode === "volume" && Audio.muted

    readonly property string icon: {
        if (root.mode === "brightness") {
            if (root.value < 0.34) return "󰃞";
            if (root.value < 0.67) return "󰃟";
            return "󰃠";
        }
        if (root.muted || root.value <= 0) return "󰝟";
        if (root.value < 0.34) return "󰕿";
        if (root.value < 0.67) return "󰖀";
        return "󰕾";
    }

    // Monitor the pill appears on: the focused one when it pops up (kept while it is shown).
    property var osdScreen: null

    function show(m: string): void {
        if (!root.shown) root.osdScreen = ShellState.focusedScreen();
        root.mode = m;
        root.shown = true;
        hideTimer.restart();
    }

    Timer {
        interval: 2500
        running: true
        onTriggered: root.armed = true
    }

    Timer {
        id: hideTimer
        interval: 1500
        onTriggered: root.shown = false
    }

    // React to changes made by anything (keys, pavucontrol, the bar...).
    Connections {
        target: Audio
        function onVolumeChanged() { if (root.armed) root.show("volume") }
        function onMutedChanged() { if (root.armed) root.show("volume") }
    }
    Connections {
        target: Brightness
        function onBrightnessChanged() { if (root.armed) root.show("brightness") }
    }

    IpcHandler {
        target: "media"

        function volumeUp(): void {
            Audio.setVolume(Math.min(1.0, Math.round((Audio.volume + root.step) * 100) / 100));
            root.show("volume");
        }
        function volumeDown(): void {
            Audio.changeVolume(-root.step);
            root.show("volume");
        }
        function toggleMute(): void {
            Audio.toggleMute();
            root.show("volume");
        }
        function brightnessUp(): void {
            Brightness.changeBrightness(root.step);
            root.show("brightness");
        }
        function brightnessDown(): void {
            Brightness.changeBrightness(-root.step);
            root.show("brightness");
        }
        // Microphone (default PipeWire source)
        function toggleMicMute(): void { Audio.toggleMicMute() }
        // MPRIS – the active player (services/Media.qml)
        function playPause(): void { Media.togglePlaying() }
        function next(): void { Media.next() }
        function previous(): void { Media.previous() }
        function stop(): void { Media.stop() }
    }

    // When the Dynamic Island shows volume/brightness, this pill stays hidden
    // (the IpcHandler above keeps working either way).
    // Presence keeps the window alive while the pill fades out (common/Presence.qml).
    Presence {
        id: presence
        open: root.shown && !ShellState.osdInIsland
    }

    LazyLoader {
        active: presence.active

        PanelWindow {
            id: osdWin
            // Focused monitor at the moment the OSD appeared (null → compositor picks).
            screen: root.osdScreen
            color: "transparent"
            anchors.bottom: true
            // ~7 % above the bottom edge (80 px on 1080p), relative to this monitor
            // (minus the transparent margin kept for the shadow).
            readonly property int screenW: osdWin.screen?.width ?? 1920
            readonly property int screenH: osdWin.screen?.height ?? 1080
            readonly property int pad: Theme.px(20)
            margins.bottom: Math.max(0, Math.round(osdWin.screenH * 0.075) - osdWin.pad)
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            implicitWidth: Math.min(Theme.px(280), osdWin.screenW - Theme.gap * 3) + osdWin.pad * 2
            implicitHeight: Theme.px(52) + osdWin.pad * 2

            // Don't intercept clicks.
            mask: Region {}

            property bool ready: false
            Component.onCompleted: osdWin.ready = true

            GlassPanel {
                id: pill
                motion: true
                shown: osdWin.ready && presence.open
                // Rises from its own bottom edge.
                originX: osdWin.width / 2
                originY: osdWin.height
                anchors.fill: parent
                anchors.margins: osdWin.pad
                radius: height / 2
                fill: Theme.glassThick
                shadowBlur: Theme.px(18)
                shadowOffsetY: Theme.px(6)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.padding * 2
                    anchors.rightMargin: Theme.padding * 2
                    spacing: Theme.padding

                    Text {
                        text: root.icon
                        color: root.muted ? Theme.fgDim : Theme.accent
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSizeLarge + Theme.fontPx(4)
                        Layout.preferredWidth: Theme.px(24)
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: Theme.px(6)
                        radius: height / 2
                        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.9)

                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, root.value))
                            height: parent.height
                            radius: parent.radius
                            color: root.muted ? Theme.fgDim : Theme.fg
                            Behavior on width { enabled: !Theme.reduceMotion; PanelSpring {} }
                        }
                    }

                    Text {
                        text: Math.round(root.value * 100)
                        color: Theme.fg
                        font.family: Theme.fontMono
                        font.pixelSize: Theme.fontSize
                        Layout.preferredWidth: Theme.px(30)
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }
    }
}
