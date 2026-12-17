import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

// Bell: a red dot when something is waiting; crossed out in Do Not Disturb.
Pill {
    padLeft: 13
    padRight: 13

    onClicked: Quickshell.execDetached(["swaync-client", "-t", "-sw"])
    onRightClicked: Quickshell.execDetached(["swaync-client", "-d", "-sw"])

    BarIcon {
        anchors.verticalCenter: parent.verticalCenter
        text: Notifications.dnd ? "\u{f009b}" : "\u{f009a}"

        Rectangle {
            color: Theme.danger
            height: 7
            radius: 3.5
            visible: Notifications.count > 0 && !Notifications.dnd
            width: 7
            x: parent.width - 5
            y: 1
        }
    }
}
