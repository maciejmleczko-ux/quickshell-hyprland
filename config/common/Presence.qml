import QtQuick

// Lifecycle of an overlay that animates out before it is unloaded.
//
//   Presence { id: presence; open: ShellState.launcherOpen }
//   LazyLoader { active: presence.active  … the window binds its `shown` to `open` }
//
// `active` turns true as soon as `open` does and stays true for Theme.exitMs after
// `open` turns false, so the exit animation can play; the LazyLoader then frees the
// window. Re-opening while it is closing cancels the unload (the window is reused and
// its animations reverse from wherever they are).
Timer {
    id: root

    property bool open: false
    property bool lingering: false
    readonly property bool active: root.open || root.lingering

    interval: Theme.exitMs
    repeat: false

    onOpenChanged: {
        if (root.open) {
            root.stop();
            root.lingering = true;
        } else {
            root.restart();
        }
    }
    onTriggered: if (!root.open) root.lingering = false
}
