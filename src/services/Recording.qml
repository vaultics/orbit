pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Recording: wf-recorder is running (a screen recording is on), and for how long
Singleton {
    id: root

    readonly property string elapsed: "%1:%2".arg(Math.floor(root.seconds / 60).toString().padStart(2, "0")).arg((root.seconds % 60).toString().padStart(2, "0"))
    property bool on: false
    property int seconds: 0
    property real startedAt: 0

    // SIGINT lets wf-recorder finish the file, like pressing the shortcut again
    function stop(): void {
        Quickshell.execDetached(["pkill", "-INT", "-x", "wf-recorder"])
    }

    // pgrep prints the pid, but only its exit code matters: 0 = running
    Process {
        id: checker

        command: ["pgrep", "-x", "wf-recorder"]

        onExited: code => {
            const running = code === 0
            if (running && !root.on)
                root.startedAt = Date.now()
            root.on = running
            root.seconds = running ? Math.floor((Date.now() - root.startedAt) / 1000) : 0
        }
    }

    // Nobody tells orbit when a recording starts, so ask every second
    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true

        onTriggered: checker.running = true
    }
}
