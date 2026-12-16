import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

// Status: Wi-Fi, Bluetooth, volume and the battery chip.
Pill {
    id: root

    readonly property var wifiIcons: ["\u{f092f}", "\u{f091f}", "\u{f0922}", "\u{f0925}", "\u{f0928}"]

    padRight: 5
    spacing: 12
    onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/settings", "network"])

    BarIcon {
        anchors.verticalCenter: parent.verticalCenter
        text: !Network.connected ? "\u{f092e}" : root.wifiIcons[Math.min(4, Math.floor(Network.strength * 5))]
    }

    BarIcon {
        anchors.verticalCenter: parent.verticalCenter
        text: !Bluetooth.on ? "\u{f00b2}" : Bluetooth.connected ? "\u{f00b1}" : "\u{f00af}"
        color: Bluetooth.on ? Theme.text : Theme.textMuted
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        BarIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: Audio.muted ? "\u{f075f}" : "\u{f057e}"
        }

        BarText {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(Audio.volume * 100)
        }
    }

    Chip {
        anchors.verticalCenter: parent.verticalCenter
        visible: Battery.present
        text: (Battery.plugged ? "\u{f0084} " : "") + Battery.percent + "%"
        fill: !Battery.plugged && Battery.percent <= 15 ? Theme.danger : Theme.accent
        ink: !Battery.plugged && Battery.percent <= 15 ? Theme.dangerText : Theme.accentText
    }
}
