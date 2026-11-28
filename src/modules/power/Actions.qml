pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property var list: [
        {
            label: "Lock",
            cmd: ["notify-send", "Lock"],
            isPrimary: true
        },
        {
            label: "Suspend",
            cmd: ["notify-send", "Suspend"]
        },
        {
            label: "Reboot",
            cmd: ["notify-send", "Reboot"]
        },
        {
            label: "Shutdown",
            cmd: ["notify-send", "Shutdown"]
        }
    ]
}
