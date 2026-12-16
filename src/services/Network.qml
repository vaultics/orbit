pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking

Singleton {
    id: root

    // Is the Wi-Fi radio on? (false for ~0.5 s after start).
    readonly property bool wifiOn: Networking.wifiEnabled

    // The Wi-Fi card, or null (no card / not ready yet)
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null

    // Name of the connected network, "" when not connected
    readonly property string ssid: root.wifi?.networks.values.find(n => n.connected)?.name ?? ""

    // Connected to a network?
    readonly property bool connected: root.ssid !== ""

    // Signal of the connected network, 0.0 ... 1.0
    readonly property real strength: root.wifi?.networks.values.find(n => n.connected)?.signalStrength ?? 0

    function setWifi(on: bool): void {
        Networking.wifiEnabled = on;
    }
}
