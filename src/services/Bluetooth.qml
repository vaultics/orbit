pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth as BT

Singleton {
    id: root

    readonly property var adapter: BT.Bluetooth.defaultAdapter

    // At least one device connected (headphones, mouse, ...)
    readonly property bool connected: BT.Bluetooth.devices.values.some(d => d.connected)

    // Radio on?
    readonly property bool on: root.adapter?.enabled ?? false

    // Functions
    function setOn(on: bool): void {
        if (root.adapter)
            root.adapter.enabled = on
    }
}
