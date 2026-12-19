pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property int count: 0
    property bool dnd: false            // Do Not Disturb.

    // Functions
    function setDnd(on: bool): void {
        Quickshell.execDetached(["swaync-client", "--dnd-" + (on ? "on" : "off"), "-sw"])
    }

    // swaync-client -swb never ends: it prints one JSON line at every change.
    Process {
        command: ["swaync-client", "-swb"]
        running: true

        stdout: SplitParser {
            onRead: line => {
                const data = JSON.parse(line)
                root.count = parseInt(data.text) || 0
                root.dnd = data.alt.startsWith("dnd")
            }
        }
    }
}
