import QtQuick
import qs.config
import qs.components
import qs.services

// Clock: the date in muted text, the time on an accent chip.
Pill {
    id: root

    property bool full: false

    padRight: 5

    onClicked: root.full = !root.full

    BarText {
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.textMuted
        text: Qt.formatDateTime(Time.now, root.full ? "dd/MM/yyyy" : "ddd d MMM")
    }

    Chip {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(Time.now, "hh:mm")
    }
}
