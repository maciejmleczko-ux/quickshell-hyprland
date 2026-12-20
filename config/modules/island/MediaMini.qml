import QtQuick
import Quickshell.Widgets
import "../../common"
import "../../services"

// Mini media player in the bar's left group (only while an MPRIS player exists):
//   [cover] title          ⏮ ⏯ ⏭
//           01:23 / 03:30
// Click on the cover or the title toggles the big media panel (ShellState.mediaPanelOpen).
// `level`: 2 = everything, 1 = cover + play/pause, 0 = hidden (minimal tier).
Row {
    id: root

    property int level: 2
    // Width the title/time column may take (BarLeft computes it from the free space).
    property real textMaxWidth: Theme.px(180)
    readonly property bool showText: root.level >= 2 && root.textMaxWidth >= Theme.px(48)
    // Everything except the text column (used by BarLeft for its width budget).
    readonly property real fixedWidth: cover.width + controls.implicitWidth + root.spacing * 2

    visible: Media.hasPlayer && root.level > 0
    spacing: Theme.px(8)

    function pad2(n: int): string { return (n < 10 ? "0" : "") + n }
    function fmt(s: real): string {
        if (!(s > 0)) return "00:00";
        const t = Math.floor(s);
        const h = Math.floor(t / 3600);
        const m = Math.floor((t % 3600) / 60);
        return (h > 0 ? h + ":" : "") + root.pad2(m) + ":" + root.pad2(t % 60);
    }
    function togglePanel(): void {
        const v = !ShellState.mediaPanelOpen;
        ShellState.closeAll();
        ShellState.mediaPanelOpen = v;
    }

    // Cover + text: one click target.
    Item {
        id: info
        anchors.verticalCenter: parent.verticalCenter
        width: cover.width + (root.showText ? texts.width + root.spacing : 0)
        height: Theme.px(26)
        scale: infoMouse.pressed ? Theme.pressScale : 1
        Behavior on scale { NumberAnimation { duration: Theme.pressMs; easing.type: Easing.OutQuad } }

        AlbumArt {
            id: cover
            anchors.verticalCenter: parent.verticalCenter
            width: Theme.px(22)
            height: width
            radius: Theme.px(5)
            source: Media.artUrl
            glyphSize: Theme.fontSizeSmall - 1
        }

        Column {
            id: texts
            visible: root.showText
            x: cover.width + root.spacing
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(root.textMaxWidth, Math.max(titleText.implicitWidth, timeText.implicitWidth))
            spacing: 0

            Text {
                id: titleText
                width: parent.width
                text: Media.title
                color: infoMouse.containsMouse ? Theme.accent : Theme.fg
                elide: Text.ElideRight
                maximumLineCount: 1
                textFormat: Text.PlainText
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.DemiBold
                Behavior on color { ColorAnimation { duration: Theme.animMs } }
            }
            Text {
                id: timeText
                width: parent.width
                text: (Media.active?.positionSupported ?? false)
                    ? root.fmt(Media.position) + " / " + root.fmt(Media.length)
                    : (Media.artist || (Media.active?.identity ?? ""))
                color: Theme.fgDim
                elide: Text.ElideRight
                maximumLineCount: 1
                textFormat: Text.PlainText
                font.family: Theme.fontMono
                font.pixelSize: Theme.fontSizeSmall - Theme.fontPx(2)
            }
        }

        MouseArea {
            id: infoMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.togglePanel()
        }
    }

    Row {
        id: controls
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        BarButton {
            visible: root.level >= 2
            implicitHeight: Theme.px(22)
            icon: "󰒮"
            iconSize: Theme.fontSize
            opacity: (Media.active?.canGoPrevious ?? false) ? 1 : 0.4
            onClicked: Media.previous()
        }
        BarButton {
            implicitHeight: Theme.px(22)
            icon: Media.playing ? "󰏤" : "󰐊"
            iconSize: Theme.fontSize + Theme.px(1)
            iconColor: Theme.accent
            onClicked: Media.togglePlaying()
        }
        BarButton {
            visible: root.level >= 2
            implicitHeight: Theme.px(22)
            icon: "󰒭"
            iconSize: Theme.fontSize
            opacity: (Media.active?.canGoNext ?? false) ? 1 : 0.4
            onClicked: Media.next()
        }
    }
}
