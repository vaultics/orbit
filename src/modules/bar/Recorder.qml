import QtQuick
import qs.config
import qs.components
import qs.services

// Recorder: a red dot and the elapsed time while the screen is recorded; click stops it
Pill {
    padLeft: 12
    spacing: 6
    visible: Recording.on

    onClicked: Recording.stop()

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.danger
        height: 10
        radius: 5
        width: 10
    }

    BarText {
        anchors.verticalCenter: parent.verticalCenter
        text: Recording.elapsed
    }
}
