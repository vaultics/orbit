pragma Singleton
import QtQuick
import Quickshell
import qs.config

Singleton {
    id: root

    property real lastTime: 0

    // name: a file in assets/sounds, without ".oga"
    function play(name: string): void {
        const now = Date.now();
        if (!Config.sounds || now - root.lastTime < 60)
            return;
        root.lastTime = now;
        Quickshell.execDetached(["pw-play", "--volume=" + Config.soundVolume, Quickshell.shellPath("assets/sounds/" + name + ".oga")]);
    }
}
