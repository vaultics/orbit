pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Awake: a systemd inhibitor keeps the laptop from locking and sleeping, lid closed too.
// systemd-run holds it as a user unit, so it outlives an orbit reload.
Singleton {
    id: root

    // Properties
    property bool on
    readonly property string unit: "orbit-awake"

    // Functions
    function refresh(): void {
        reader.running = true
    }

    function toggle(): void {
        toggler.running = true
    }

    // Process

    // is-active prints "active" or "inactive" and ends.
    Process {
        id: reader

        command: ["systemctl", "--user", "is-active", root.unit]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.on = this.text.trim() === "active"
        }
    }

    // On: stop the unit. Off: Start one that holds the inhibitor until stopped.
    // --collect: a unit that failed is cleared, so the name is free next time.
    Process {
        id: toggler

        command: root.on ? ["systemctl", "--user", "stop", root.unit] : ["systemd-run", "--user", "--quiet", "--collect", "--unit=" + root.unit, "systemd-inhibit", "--what=idle:sleep:handle-lid-switch", "--who=orbit", "--why=Awake", "--mode=block", "sleep", "infinity"]

        onExited: root.refresh()
    }
}
