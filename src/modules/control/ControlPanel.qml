import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services
import QtQuick.Layouts
import Quickshell.Wayland

PanelWindow {
    id: root

    // Properties
    property bool shown: true
    visible: root.shown || background.opacity > 0

    // Styles
    color: "transparent"
    implicitWidth: content.implicitWidth + 50
    implicitHeight: content.implicitHeight + 50

    // Key configs
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    Rectangle {
        id: background

        // Styles
        anchors.fill: parent
        color: Theme.bg
        radius: Theme.radius
        opacity: root.shown ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }

        // Key binding configs
        focus: true
        Keys.onEscapePressed: root.shown = false
        Keys.onUpPressed: Audio.setVolume(Math.round((Audio.volume + 0.05) * 20) / 20)
        Keys.onDownPressed: Audio.setVolume(Math.round((Audio.volume - 0.05) * 20) / 20)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_M) {
                Audio.setMuted(!Audio.muted);
            }
        }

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
