import QtQuick
import Quickshell.Hyprland
import "../../common"
import "../../services"

// Left group of the bar:  launcher · settings (sidebar) · workspaces · open apps (BarApps)
//                         · mini player | window title
//
// `budget` is the width this group may use (BarRow / IslandWindow compute it so the centre
// stays in the middle); the app icons take what they need first (up to their tier limit,
// the rest go into a "+N" chip), then the media title and window title are elided to fit.
// The window title is shown only when there is no mini player (and from tier 2 up).
Row {
    id: root

    required property HyprlandMonitor monitor
    property int tier: 3
    property real budget: 100000
    // Flat bar: the mini player lives here. Floating island: it lives in the centre.
    property bool showMedia: true

    // Shorter when the app icons are shown (the focused app is marked there already).
    readonly property real titleMax: root.tier >= 3 ? (apps.visible ? Theme.px(170) : Theme.px(220)) : Theme.px(130)
    readonly property real free: root.budget - fixed.implicitWidth - root.spacing
    // What is left for the mini player / title after the app icons.
    readonly property real freeAfterApps: root.free - (apps.visible ? apps.implicitWidth + root.spacing : 0)

    spacing: Theme.px(10)

    Row {
        id: fixed
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.px(6)

        BarButton {
            anchors.verticalCenter: parent.verticalCenter
            icon: "󰣇"
            iconColor: Theme.accent
            highlighted: ShellState.launcherOpen
            onClicked: ShellState.launcherOpen = !ShellState.launcherOpen
        }
        // Cog: left click – tools sidebar (timer, stopwatch, pomodoro, notes …),
        // right click – settings panel (also SUPER + , and the cog in the sidebar rail).
        BarButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.tier >= 1
            icon: String.fromCodePoint(0xF0493) // mdi cog
            highlighted: ShellState.sidebarOpen || ShellState.settingsOpen
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    const s = !ShellState.settingsOpen;
                    ShellState.closeAll();
                    ShellState.settingsOpen = s;
                    return;
                }
                const v = !ShellState.sidebarOpen;
                ShellState.closeAll();
                ShellState.sidebarOpen = v;
            }
        }
        Item { width: Theme.px(2); height: 1 }
        Workspaces {
            anchors.verticalCenter: parent.verticalCenter
            monitor: root.monitor
            dots: root.tier <= 1
        }
    }

    BarApps {
        id: apps
        anchors.verticalCenter: parent.verticalCenter
        monitor: root.monitor
        tier: root.tier
        // Keep room for the mini player's cover + play button (flat style).
        budget: root.free - (media.visible ? media.fixedWidth + root.spacing : 0)
    }

    MediaMini {
        id: media
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showMedia && Media.hasPlayer && media.level > 0
        level: root.tier >= 2 ? 2 : root.tier === 1 ? 1 : 0
        textMaxWidth: Math.min(root.titleMax, root.freeAfterApps - media.fixedWidth - media.spacing)
    }

    WindowTitle {
        anchors.verticalCenter: parent.verticalCenter
        monitor: root.monitor
        allowed: root.tier >= 2 && !(root.showMedia && Media.hasPlayer)
        maxWidth: Math.min(root.titleMax, root.freeAfterApps)
        font.family: Theme.fontMono
        font.pixelSize: Theme.fontSizeSmall
    }
}
