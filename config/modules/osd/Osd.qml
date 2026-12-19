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
    LazyLoader {
        active: root.shown && !ShellState.osdInIsland

        PanelWindow {
            id: osdWin
            // Focused monitor at the moment the OSD appeared (null → compositor picks).
            screen: root.osdScreen
            color: "transparent"
            anchors.bottom: true
            // ~7 % above the bottom edge (80 px on 1080p), relative to this monitor.
            readonly property int screenW: osdWin.screen?.width ?? 1920
            readonly property int screenH: osdWin.screen?.height ?? 1080
            margins.bottom: Math.round(osdWin.screenH * 0.075)
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.namespace: "hyprshell-osd"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            implicitWidth: Math.min(Theme.px(280), osdWin.screenW - Theme.gap * 3)
            implicitHeight: Theme.px(52)

            // Don't intercept clicks.
            mask: Region {}

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: Theme.bg
                border.width: 1
                border.color: Theme.surfaceHi

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theme.padding * 2
                    anchors.rightMargin: Theme.padding * 2
                    spacing: Theme.padding

                    Text {
                        text: root.icon
                        color: root.muted ? Theme.fgDim : Theme.accent
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeLarge + 4
                        Layout.preferredWidth: 24
                        horizontalAlignment: Text.AlignHCenter
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 8
                        radius: 4
                        color: Theme.surface

                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, root.value))
                            height: parent.height
                            radius: parent.radius
                            color: root.muted ? Theme.fgDim : Theme.accent
                            Behavior on width { NumberAnimation { duration: Theme.animMs / 2 } }
                        }
                    }

                    Text {
                        text: Math.round(root.value * 100)
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        Layout.preferredWidth: 30
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }
    }
}
