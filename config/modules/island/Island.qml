import QtQuick
import Quickshell
import "../../common"
import "../../services"

// The bar + Dynamic Island, one window per monitor (IslandWindow). Settings.barStyle picks
// a full-width flat bar whose centre morphs (default) or the floating pill that holds the
// whole bar; Settings.barPosition puts it at the top or the bottom of the screen.
// The island morphs into the expanded media player, the weather card and short peeks.
//
// One window per screen (Variants over Quickshell.screens). The bar and the cards show
// everywhere; the peeks (notification, volume/brightness) only appear on the focused
// monitor (see IslandWindow.peeksHere).
//
// Shared peek state lives here; each window derives its own mode from it plus
// its own hover/click state.
// Priority: osd peek > notification peek > expanded card > compact bar.
Scope {
    id: root

    // ── Volume / brightness peek ────────────────────────────
    property string osdMode: "volume" // "volume" | "brightness"
    property bool osdShown: false
    // Ignore value changes while the services start up (same as Osd.qml).
    property bool osdArmed: false

    readonly property real osdValue: root.osdMode === "volume" ? Audio.volume : Brightness.brightness
    readonly property bool osdMuted: root.osdMode === "volume" && Audio.muted
    readonly property string osdIcon: {
        if (root.osdMode === "brightness") {
            if (root.osdValue < 0.34) return "󰃞";
            if (root.osdValue < 0.67) return "󰃟";
            return "󰃠";
        }
        if (root.osdMuted || root.osdValue <= 0) return "󰝟";
        if (root.osdValue < 0.34) return "󰕿";
        if (root.osdValue < 0.67) return "󰖀";
        return "󰕾";
    }

    function showOsd(m: string): void {
        if (!root.osdArmed || !ShellState.osdInIsland) return;
        root.osdMode = m;
        root.osdShown = true;
        osdTimer.restart();
    }

    Timer {
        interval: 2500
        running: true
        onTriggered: root.osdArmed = true
    }
    Timer {
        id: osdTimer
        interval: 1500
        onTriggered: root.osdShown = false
    }
    Connections {
        target: Audio
        function onVolumeChanged() { root.showOsd("volume") }
        function onMutedChanged() { root.showOsd("volume") }
    }
    Connections {
        target: Brightness
        function onBrightnessChanged() { root.showOsd("brightness") }
    }

    // ── Notification peek ───────────────────────────────────
    property bool notifShown: false
    property string notifAppName: ""
    property string notifSummary: ""
    property string notifBody: ""
    property string notifIcon: ""

    function dismissNotif(): void {
        root.notifShown = false;
        notifTimer.stop();
    }

    // SUPER+N / SUPER+CTRL+N (Notifs.dismissLatest / clearAll) also close the peek.
    Connections {
        target: Notifs
        function onDismissedByShortcut(): void { root.dismissNotif() }
    }

    Timer {
        id: notifTimer
        interval: 3000
        onTriggered: root.notifShown = false
    }

    // Every new notification from the shared server (Notifs). No peek in Do Not Disturb.
    Connections {
        target: Notifs.server
        function onNotification(n) {
            // lastGeneration: re-announced after a config reload (keepOnReload), not new.
            if (ShellState.dndEnabled || !n || n.lastGeneration) return;
            // Copy the strings: the Notification object is destroyed when it closes.
            root.notifAppName = n.appName || "";
            root.notifSummary = n.summary || n.appName || "Powiadomienie";
            root.notifBody = (n.body || "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim();
            let icon = "";
            // image → app icon → .desktop entry (desktop-entry hint, then guessed from the app name)
            const a = n.appIcon
                || (n.desktopEntry ? (DesktopEntries.byId(n.desktopEntry)?.icon ?? "") : "")
                || (n.appName ? (DesktopEntries.heuristicLookup(n.appName)?.icon ?? "") : "");
            if (n.image) icon = n.image;
            else if (a.startsWith("/")) icon = "file://" + a;
            else if (a.startsWith("file:") || a.startsWith("image:")) icon = a;
            else if (a) icon = Quickshell.iconPath(a, true);
            root.notifIcon = icon;
            root.notifShown = true;
            notifTimer.restart();
        }
    }

    Variants {
        model: Quickshell.screens

        IslandWindow {
            required property var modelData
            screen: modelData
            island: root
        }
    }
}
