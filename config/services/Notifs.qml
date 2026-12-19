pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import "../common"

// Notification daemon (org.freedesktop.Notifications).
// - `server.trackedNotifications` holds the history (every notification is tracked).
// - `popups` holds the notifications currently shown as popups.
Singleton {
    id: root

    readonly property alias server: server
    readonly property var history: server.trackedNotifications.values
    readonly property int count: root.history.length
    property var popups: []

    // Emitted when a keyboard shortcut dismissed/cleared notifications (the island hides its peek).
    signal dismissedByShortcut()

    // Newest notification shown as a popup, otherwise the newest one in history.
    readonly property var latest: root.popups.length > 0 ? root.popups[0]
        : (root.history.length > 0 ? root.history[root.history.length - 1] : null)

    function removePopup(n: QtObject): void {
        root.popups = root.popups.filter(p => p !== n);
    }

    // Hide a popup but keep the notification in history.
    function hidePopup(n: QtObject): void { root.removePopup(n) }

    function clearAll(): void {
        const all = Array.from(root.history);
        for (const n of all) n.dismiss();
        root.popups = [];
        root.dismissedByShortcut();
    }

    // SUPER+N: close the newest popup (the notification is dismissed, like a left click).
    function dismissLatest(): void {
        const n = root.latest;
        if (n) n.dismiss();
        root.dismissedByShortcut();
    }

    // SUPER+ALT+N: run the newest notification's default action (or its only action).
    function invokeLatest(): void {
        const n = root.latest;
        if (!n) return;
        const actions = Array.from(n.actions || []);
        const a = actions.find(x => x.identifier === "default") ?? (actions.length === 1 ? actions[0] : null);
        if (a) a.invoke();
        else n.dismiss();
        root.dismissedByShortcut();
    }

    // Hide every popup, keep the history.
    function hidePopups(): void {
        root.popups = [];
        root.dismissedByShortcut();
    }

    IpcHandler {
        target: "notifications"
        function dismissLatest(): void { root.dismissLatest() }
        function invokeLatest(): void { root.invokeLatest() }
        function clearAll(): void { root.clearAll() }
        function hidePopups(): void { root.hidePopups() }
        function toggleDnd(): void { ShellState.dndEnabled = !ShellState.dndEnabled }
        function count(): int { return root.count }
    }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        actionsSupported: true
        actionIconsSupported: false
        imageSupported: true
        inlineReplySupported: false

        onNotification: n => {
            n.tracked = true;
            // Notification objects are destroyed after they close.
            n.closed.connect(() => root.removePopup(n));
            if (!ShellState.dndEnabled) root.popups = [n].concat(root.popups);
        }
    }
}
