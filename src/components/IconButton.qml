import QtQuick
import qs.config

Rectangle {
    id: root

    // Properties
    property color fill: Theme.control
    property string icon: ""
    property color ink: Theme.text

    // Signal
    signal clicked

    // Styles
    color: mouse.containsMouse ? Qt.lighter(root.fill, 1.15) : root.fill
    implicitHeight: 40
    implicitWidth: 40
    radius: Theme.radiusSm

    Text {
        anchors.centerIn: parent
        color: root.ink
        font.family: Theme.fontIcon
        font.pixelSize: 18
        text: root.icon
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true

        onClicked: root.clicked()
    }
}
