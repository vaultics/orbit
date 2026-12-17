import QtQuick
import qs.config

// Button: a rounded box with a label. Use it like any QML type:
//  Button {text: "Hello"; onClicked: console.log("hi")}

Rectangle {
    id: root

    property color baseColor: root.primary ? Theme.accent : Qt.lighter(Theme.bg, 1.4)
    property bool primary: false
    property string text: "Button"

    signal clicked

    color: mouse.pressed ? Qt.darker(root.baseColor, 1.2) : mouse.containsMouse ? Qt.lighter(root.baseColor, 1.2) : root.baseColor
    implicitHeight: label.implicitHeight + 16
    implicitWidth: label.implicitWidth + 32
    radius: Theme.radiusSm

    Text {
        id: label

        anchors.centerIn: parent
        color: root.primary ? Theme.accentText : Theme.text
        font.pixelSize: Theme.sizeSmall
        text: root.text
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true

        onClicked: root.clicked()
    }
}
