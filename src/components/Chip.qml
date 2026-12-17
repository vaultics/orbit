import QtQuick
import qs.config

// Chip: a small accent box inside a pill (the time, the battery)
Rectangle {
    id: root

    property color fill: Theme.accent
    property color ink: Theme.accentText
    property string text: ""

    color: root.fill
    implicitHeight: 26
    implicitWidth: label.implicitWidth + 20
    radius: Theme.radiusSm

    Text {
        id: label

        anchors.centerIn: parent
        color: root.ink
        font.family: Theme.fontText
        font.pixelSize: Theme.sizeBar
        font.weight: Font.DemiBold
        text: root.text
    }
}
