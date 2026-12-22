pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property bool micMuted: root.source?.audio?.muted ?? false
    readonly property bool muted: root.sink?.audio?.muted ?? false

    // The default output (speaker / headphones). null for ~0.5s after start.
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    // 0.0 ... 1.0, and 0 while sink is not ready yet.
    readonly property real volume: root.sink?.audio?.volume ?? 0

    // Functions
    function setMicMuted(m: bool): void {
        if (root.source?.audio)
            root.source.audio.muted = m
    }

    function setMuted(m: bool): void {
        root.sink.audio.muted = m
    }

    function setVolume(v: real): void {
        if (root.sink?.audio) {
            root.sink.audio.volume = Math.max(0, Math.min(1, v))
            // changing the volume unmutes, like Gnome and KDE
            root.sink.audio.muted = false
        }
    }

    // Without this, Pipewire does not send volume data for the sink.
    PwObjectTracker {
        objects: [root.sink, root.source]
    }
}
