pragma Singleton
import QtQuick
import Quickshell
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

    function removePopup(n: QtObject): void {
        root.popups = root.popups.filter(p => p !== n);
    }

    // Hide a popup but keep the notification in history.
    function hidePopup(n: QtObject): void { root.removePopup(n) }

    function clearAll(): void {
        const all = Array.from(root.history);
        for (const n of all) n.dismiss();
        root.popups = [];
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
