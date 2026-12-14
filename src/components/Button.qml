import QtQuick
import qs.config

// Button: a rounded box with a label. Use it like any QML type:
//  Button {text: "Hello"; onClicked: console.log("hi")}

Rectangle {
    id: root

    // --- what users of this component can set (its "props") ---
    property string text: "Button"
    property bool primary: false

    // --- what it tells its users (its "events") ---
    signal clicked

    // --- Color config ---
    property color baseColor: root.primary ? Theme.accent : Qt.lighter(Theme.bg, 1.4)

    implicitWidth: label.implicitWidth + 32
    implicitHeight: label.implicitHeight + 16
    radius: Theme.radius / 2
    color: mouse.pressed ? Qt.darker(root.baseColor, 1.2) : mouse.containsMouse ? Qt.lighter(root.baseColor, 1.2) : root.baseColor

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.primary ? Theme.accentText : Theme.text
        font.pixelSize: Theme.sizeSmall
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
