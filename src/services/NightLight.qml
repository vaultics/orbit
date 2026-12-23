pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Properties
    property bool on: false

    // Functions
    function refresh(): void {
        reader.running = true
    }

    function toggle(): void {
        setter.command = ["hyprctl", "hyprsunset"].concat(root.on ? ["temperature", "6500"] : ["temperature", "4500"])
        setter.running = true
    }

    // Process
    // This process run command to get temperature value.
    Process {
        id: reader

        command: ["hyprctl", "hyprsunset", "temperature"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.on = parseInt(this.text) < 6000
        }
    }

    Process {
        id: setter

        onExited: root.refresh()
    }
}
