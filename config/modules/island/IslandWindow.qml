import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import "../../common"
import "../../services"

// One Dynamic Island window (Island.qml creates one per screen).
// The window is sized for the largest state and is transparent; only the pill
// takes input (mask), so everything around it is click-through.
PanelWindow {
    id: win

    required property var island

    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(win.screen)
    // Peeks (notification / OSD) only on the focused monitor.
    readonly property bool peeksHere: Quickshell.screens.length <= 1 || (win.monitor?.focused ?? false)

    // ── Geometry ────────────────────────────────────────────
    readonly property int compactH: Theme.barHeight - 6
    readonly property int topY: (Theme.barHeight - win.compactH) / 2
    readonly property int fullW: 380
    readonly property int fullH: 156
    readonly property int notifW: 360
    readonly property int notifH: 64
    readonly property int osdW: 300
    readonly property int osdH: 40
    readonly property int mediaW: Theme.islandCompactMaxWidth - 10
    // Room around the largest state for the springy overshoot.
    readonly property int slack: 24

    // ── State ───────────────────────────────────────────────
    readonly property bool hovered: hover.hovered
    // Stays true for a moment after the pointer leaves, so the pill doesn't flicker.
    property bool hoverHeld: false
    // Expanded by a click (stays open until clicked again or hovered out).
    property bool pinned: false
    readonly property bool expanded: win.hoverHeld || win.pinned

    readonly property string mode: {
        if (win.island.osdShown && win.peeksHere) return "osd";
        if (win.island.notifShown && win.peeksHere) return "notif";
        if (Media.hasPlayer && win.expanded) return "mediaFull";
        if (Media.hasPlayer) return "media";
        return "idle";
    }

    readonly property int targetW: {
        switch (win.mode) {
        case "osd": return win.osdW;
        case "notif": return win.notifW;
        case "mediaFull": return win.fullW;
        case "media": return win.mediaW;
        default: return Math.min(win.mediaW, idleRow.implicitWidth + Theme.padding * 3);
        }
    }
    readonly property int targetH: {
        switch (win.mode) {
        case "osd": return win.osdH;
        case "notif": return win.notifH;
        case "mediaFull": return win.fullH;
        default: return win.compactH;
        }
    }
    readonly property real targetRadius: Math.min(win.targetH / 2, 28)

    onHoveredChanged: {
        if (win.hovered) {
            leaveTimer.stop();
            win.hoverHeld = true;
        } else {
            leaveTimer.restart();
        }
    }
    Timer {
        id: leaveTimer
        interval: 250
        onTriggered: {
            win.hoverHeld = false;
            win.pinned = false;
        }
    }

    // ── Window ──────────────────────────────────────────────
    anchors.top: true // top only → horizontally centred by the compositor
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    // Hide over fullscreen windows (Overlay would otherwise cover them).
    visible: !(win.monitor?.activeWorkspace?.hasFullscreen ?? false)

    WlrLayershell.namespace: "hyprshell-island"
    // Overlay so it is always above the bar (same Top layer would leave the order up to the compositor).
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    implicitWidth: win.fullW + win.slack * 2
    implicitHeight: win.topY + win.fullH + win.slack

    mask: Region {
        item: pill
        radius: pill.radius
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // ── The pill ────────────────────────────────────────────
    ClippingRectangle {
        id: pill

        x: (win.width - pill.width) / 2
        y: win.topY
        width: win.targetW
        height: win.targetH
        radius: win.targetRadius
        color: Theme.islandBg

        Behavior on width { NumberAnimation { duration: Theme.animMs * 2.2; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }
        Behavior on height { NumberAnimation { duration: Theme.animMs * 2.2; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
        Behavior on radius { NumberAnimation { duration: Theme.animMs * 2; easing.type: Easing.OutCubic } }

        HoverHandler {
            id: hover
        }

        // Background click: expand/collapse media, dismiss a notification peek.
        MouseArea {
            anchors.fill: parent
            cursorShape: win.mode === "media" || win.mode === "notif" ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                if (win.mode === "notif") {
                    win.island.dismissNotif();
                } else if (win.mode === "media") {
                    win.pinned = true;
                    win.hoverHeld = true;
                } else if (win.mode === "mediaFull") {
                    win.pinned = false;
                    win.hoverHeld = false;
                }
            }
        }

        // ── Idle: clock (+ date on hover) ───────────────────
        IslandPage {
            active: win.mode === "idle"
            pageWidth: win.targetW
            pageHeight: win.compactH

            Row {
                id: idleRow
                anchors.centerIn: parent
                spacing: Theme.gap

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    font.bold: true
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: win.hovered
                    text: Qt.formatDateTime(clock.date, "ddd, d MMM")
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }

        // ── Media, compact ──────────────────────────────────
        IslandPage {
            active: win.mode === "media"
            pageWidth: win.mediaW
            pageHeight: win.compactH

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 4
                anchors.rightMargin: Theme.padding
                spacing: Theme.gap

                AlbumArt {
                    Layout.preferredWidth: win.compactH - 8
                    Layout.preferredHeight: win.compactH - 8
                    radius: (win.compactH - 8) / 2
                    source: Media.artUrl
                    glyphSize: Theme.fontSizeSmall
                }
                Text {
                    Layout.fillWidth: true
                    text: Media.title
                    color: Theme.fg
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                }
                Text {
                    visible: !Media.playing
                    text: "󰏤"
                    color: Theme.fgDim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                EqBars {
                    visible: Media.playing
                    playing: Media.playing && win.mode === "media"
                    maxHeight: 12
                }
            }
        }

        // ── Media, expanded card ────────────────────────────
        IslandPage {
            active: win.mode === "mediaFull"
            pageWidth: win.fullW
            pageHeight: win.fullH

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.padding + 6
                spacing: Theme.gap

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.padding + 2

                    AlbumArt {
                        Layout.preferredWidth: 56
                        Layout.preferredHeight: 56
                        radius: Theme.radius + 2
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
                            font.pixelSize: Theme.fontSize
                            font.bold: true
                        }
                        Text {
                            Layout.fillWidth: true
                            text: Media.artist || (Media.active?.identity ?? "")
                            color: Theme.fgDim
                            elide: Text.ElideRight
                            maximumLineCount: 1
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall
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
                        font.family: Theme.font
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
                        font.family: Theme.font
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
                anchors.leftMargin: Theme.padding + 4
                anchors.rightMargin: Theme.padding * 2
                spacing: Theme.padding

                Item {
                    Layout.preferredWidth: 36
                    Layout.preferredHeight: 36

                    Text {
                        anchors.centerIn: parent
                        visible: notifIcon.status !== Image.Ready
                        text: "󰂚"
                        color: Theme.accent
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeLarge + 6
                    }
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Theme.radius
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
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: win.island.notifAppName
                        color: Theme.fgDim
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall - 1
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
                        font.bold: true
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: win.island.notifBody
                        color: Theme.fgDim
                        elide: Text.ElideRight
                        maximumLineCount: 1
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
                    font.family: Theme.font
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
                        Behavior on width { NumberAnimation { duration: Theme.animMs / 2 } }
                    }
                }
                Text {
                    Layout.preferredWidth: 28
                    horizontalAlignment: Text.AlignRight
                    text: Math.round(win.island.osdValue * 100)
                    color: Theme.fg
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }
    }
}
