pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // brightnessctl only reaches the laptop's own screen (eDP; LVDS / DSI on other machines).
    // Lid closed or a desktop: that screen is not in the list, the slider has nothing to change.
    readonly property bool available: Quickshell.screens.some(s => /^(eDP|LVDS|DSI)/.test(s.name))

    // 0.0 .. 1.0
    property real value: 0

    // Read the screen brightness again (keys may have changed it)
    function refresh(): void {
        reader.running = true
    }

    function set(v: real): void {
        // never fully black
        root.value = Math.max(0.05, Math.min(1, v))
        Quickshell.execDetached(["brightnessctl", "--quiet", "set", Math.round(root.value * 100) + "%"])
    }

    // brightnessctl -m prints one line: device,class,raw,percent%,max
    Process {
        id: reader

        command: ["brightnessctl", "-m"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.value = parseInt(this.text.split(",")[3]) / 100
        }
    }
}
