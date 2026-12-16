import QtQuick
import qs.config

// Chip: a small accent box inside a pill (the time, the battery)
Rectangle {
    id: root

    property string text: ""
    property color fill: Theme.accent
    property color ink: Theme.accentText

    implicitWidth: label.implicitWidth + 20
    implicitHeight: 26
    radius: Theme.radiusSm
    color: root.fill

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.ink
        font.family: Theme.fontText
        font.pixelSize: Theme.sizeBar
        font.weight: Font.DemiBold
    }
}
