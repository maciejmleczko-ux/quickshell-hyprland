import QtQuick
import ".."
import "../desktop.js" as D
import "../../../services"

// "sys-disk": used space of one mount point (option "mount", default "/").
GaugeCard {
    id: root
    readonly property string mount: String(root.opt("mount", "/")).trim() || "/"
    readonly property var d: SystemStats.disks[root.mount] ?? null
    value: root.d ? root.d.used / root.d.size : 0
    valueText: root.d ? Math.round(root.value * 100) + "%" : "–"
    caption: "DYSK " + (root.mount.length > 12 ? "…" + root.mount.slice(-10) : root.mount)
    icon: 0xF02CA
    detail: root.d ? "wolne " + D.bytes(root.d.size - root.d.used) : (root.editing ? "brak montowania" : "")
    showHistory: false

    readonly property bool sampling: root.live || root.preview
    onSamplingChanged: root.sampling ? SystemStats.acquire() : SystemStats.release()
    // Mount point currently registered with SystemStats (df only runs for watched mounts).
    property string watched: ""
    Component.onCompleted: {
        root.watched = root.mount;
        SystemStats.watchMount(root.watched);
        if (root.sampling) SystemStats.acquire();
    }
    Component.onDestruction: {
        SystemStats.unwatchMount(root.watched);
        if (root.sampling) SystemStats.release();
    }
    onMountChanged: if (root.watched !== "" && root.watched !== root.mount) {
        SystemStats.unwatchMount(root.watched);
        root.watched = root.mount;
        SystemStats.watchMount(root.watched);
    }
}
