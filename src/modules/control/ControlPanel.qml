import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import QtQuick.Layouts

PanelWindow {
    id: root
    color: "transparent"
    implicitWidth: content.implicitWidth + 50
    implicitHeight: content.implicitHeight + 50

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        radius: Theme.radius

        ColumnLayout {
            id: content
            anchors.centerIn: parent
            spacing: 12

            RowLayout {

                Text {
                    Layout.fillWidth: true
                    color: Theme.text
                    text: "Volume " + Math.round(Audio.volume * 100) + "%" + (Audio.muted ? " (muted)" : "")
                }

                Slider {
                    value: Audio.volume
                    onMoved: v => Audio.setVolume(Math.round(v * 20) / 20)
                    dimmed: Audio.muted
                }

                Toggle {
                    checked: Audio.muted
                    onToggle: m => Audio.setMuted(m)
                }
            }

            RowLayout {
                spacing: 12

                Text {
                    Layout.fillWidth: true
                    color: Theme.text
                    text: "Wifi: " + (!Network.wifiOn ? "Off" : !Network.connected ? "Not connected" : Network.ssid)
                }

                Toggle {
                    checked: Network.wifiOn
                    onToggle: c => Network.setWifi(c)
                }
            }
        }
    }
}
