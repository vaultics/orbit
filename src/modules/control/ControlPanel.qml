import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

PanelWindow {
    id: root
    color: "transparent"
    implicitWidth: content.implicitWidth + 50
    implicitHeight: content.implicitHeight + 50

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        radius: Theme.radius

        Column {
            id: content
            anchors.centerIn: parent
            spacing: 12

            Text {
                color: Theme.text
                text: "Volume " + Math.round(Audio.volume * 100) + "%" + (Audio.muted ? " (muted)" : "")
            }

            Slider {
                value: Audio.volume
                onMoved: v => Audio.setVolume(Math.round(v * 20) / 20)
                enabled: !Audio.muted
            }
        }
    }
}
