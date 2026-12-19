pragma Singleton
import QtQuick
import QtQml.Models
import Quickshell
import Quickshell.Services.Mpris

// MPRIS media players. `active` is the player that is playing right now,
// otherwise the one that played most recently, otherwise the first one.
Singleton {
    id: root

    readonly property list<MprisPlayer> players: Mpris.players.values
    // Last player seen playing. Object properties are cleared automatically when the player goes away.
    property MprisPlayer lastActive: null

    readonly property MprisPlayer active: {
        const list = Array.from(root.players);
        const playing = list.find(p => p.isPlaying);
        if (playing) return playing;
        if (root.lastActive && list.includes(root.lastActive)) return root.lastActive;
        return list.length > 0 ? list[0] : null;
    }

    readonly property bool hasPlayer: root.active !== null
    readonly property bool playing: root.active?.isPlaying ?? false
    readonly property string title: root.active?.trackTitle || "Unknown title"
    readonly property string artist: root.active?.trackArtist ?? ""
    readonly property string artUrl: root.active?.trackArtUrl ?? ""
    readonly property real length: root.active?.length ?? 0
    // Bound to player.position; refreshed by the timer below while playing.
    readonly property real position: root.active?.positionSupported ? root.active.position : 0
    readonly property real progress: root.length > 0 ? Math.max(0, Math.min(1, root.position / root.length)) : 0

    function togglePlaying(): void { if (root.active?.canTogglePlaying) root.active.togglePlaying() }
    function next(): void { if (root.active?.canGoNext) root.active.next() }
    function previous(): void { if (root.active?.canGoPrevious) root.active.previous() }
    function stop(): void { if (root.active?.canControl) root.active.stop() }

    // Remember which player was playing last.
    Instantiator {
        model: Mpris.players
        delegate: Connections {
            required property MprisPlayer modelData
            target: modelData
            function onIsPlayingChanged() { if (modelData.isPlaying) root.lastActive = modelData }
        }
    }

    // MprisPlayer.position does not update reactively; poke it while playing (see MprisPlayer docs).
    Timer {
        running: root.playing && (root.active?.positionSupported ?? false)
        interval: 1000
        repeat: true
        onTriggered: root.active.positionChanged()
    }

    function formatTime(s: real): string {
        if (!(s > 0)) return "0:00";
        const t = Math.floor(s);
        const m = Math.floor(t / 60);
        const sec = t % 60;
        return m + ":" + (sec < 10 ? "0" : "") + sec;
    }
}
