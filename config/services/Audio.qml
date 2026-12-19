pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Default PipeWire sink volume/mute + default source (microphone) mute.
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool ready: root.sink !== null && root.sink.ready && root.sink.audio !== null
    readonly property real volume: root.ready ? root.sink.audio.volume : 0
    readonly property bool muted: root.ready ? root.sink.audio.muted : false

    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool micReady: root.source !== null && root.source.ready && root.source.audio !== null
    readonly property bool micMuted: root.micReady ? root.source.audio.muted : false

    // Bind the sink and source so their audio properties are populated and writable.
    PwObjectTracker {
        objects: [root.sink, root.source].filter(n => n !== null)
    }

    function setVolume(v: real): void {
        if (!root.ready) return;
        const clamped = Math.max(0, Math.min(1, v));
        if (clamped > 0 && root.sink.audio.muted) root.sink.audio.muted = false;
        root.sink.audio.volume = clamped;
    }

    function changeVolume(delta: real): void {
        // Round to 1% so repeated steps don't drift.
        root.setVolume(Math.round((root.volume + delta) * 100) / 100);
    }

    function toggleMute(): void {
        if (!root.ready) return;
        root.sink.audio.muted = !root.sink.audio.muted;
    }

    function toggleMicMute(): void {
        if (!root.micReady) return;
        root.source.audio.muted = !root.source.audio.muted;
    }
}
