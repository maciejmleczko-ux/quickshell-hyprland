pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Quick notes of the sidebar, persisted in ~/.local/state/hyprshell/notes.json:
//   { "notes": [ { "id": "…", "text": "…", "done": false, "created": 1766150000000 } ] }
// Newest first. The file is watched, so edits made by hand show up immediately.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (root.home + "/.local/state")
    readonly property string stateFile: root.stateHome + "/hyprshell/notes.json"

    property bool ready: false
    readonly property var notes: store.notes
    readonly property int count: root.notes.length
    readonly property int openCount: root.notes.filter(n => !n.done).length

    function newId(): string {
        return Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36);
    }

    function add(text: string): void {
        const t = String(text || "").trim();
        if (t === "") return;
        store.notes = [{ id: root.newId(), text: t, done: false, created: Date.now() }].concat(Array.from(store.notes));
    }
    function edit(id: string, text: string): void {
        const t = String(text || "").trim();
        if (t === "") { root.remove(id); return; }
        store.notes = Array.from(store.notes).map(n => n.id === id ? Object.assign({}, n, { text: t }) : n);
    }
    function toggle(id: string): void {
        store.notes = Array.from(store.notes).map(n => n.id === id ? Object.assign({}, n, { done: !n.done }) : n);
    }
    function remove(id: string): void {
        store.notes = Array.from(store.notes).filter(n => n.id !== id);
    }
    function clearDone(): void {
        store.notes = Array.from(store.notes).filter(n => !n.done);
    }

    FileView {
        id: file
        path: root.stateFile
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: if (root.ready) file.writeAdapter()
        onLoaded: root.ready = true
        onLoadFailed: error => root.ready = true

        JsonAdapter {
            id: store
            property var notes: []
        }
    }

    IpcHandler {
        target: "notes"
        function add(text: string): void { root.add(text) }
        function list(): string {
            return root.notes.map(n => (n.done ? "[x] " : "[ ] ") + n.text).join("\n");
        }
        function clearDone(): void { root.clearDone() }
    }
}
