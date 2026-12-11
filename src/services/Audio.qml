pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    // The default output (speaker / headphones). null for ~0.5s after start.
    readonly property PwNode sink: Pipewire.defaultAudioSink

    // 0.0 ... 1.0, and 0 while sink is not ready yet.
    readonly property real volume: root.sink?.audio?.volume ?? 0
    readonly property bool muted: root.sink?.audio?.muted ?? false

    function setVolume(v: real): void {
        if (root.sink?.audio) {
            root.sink.audio.volume = Math.max(0, Math.min(1, v));
            root.sink.audio.muted = false;   // changing the volume unmutes, like Gnome and KDE
        }
    }

    function setMuted(m: bool): void {
        root.sink.audio.muted = m;
    }

    // Without this, Pipewire does not send volume data for the sink.
    PwObjectTracker {
        objects: [root.sink]
    }
}
