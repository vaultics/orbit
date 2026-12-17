pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property var device: UPower.displayDevice

    // 0 .. 100
    readonly property int percent: Math.round((root.device?.percentage ?? 0) * 100)

    // Plugged in? (also true while the charge limit holds the battery).
    readonly property bool plugged: !UPower.onBattery

    // false on a machine without a battery.
    readonly property bool present: root.device?.isLaptopBattery ?? false
}
