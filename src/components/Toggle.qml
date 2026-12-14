import QtQuick
import qs.config

Rectangle {
    id: root

    // Properties
    property bool checked: false

    // Signal
    signal toggle(bool checked)

    // Styles
    implicitWidth: 44
    implicitHeight: 24
    radius: height / 2
    color: checked ? Theme.accent : Qt.lighter(Theme.bg, 1.6)

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    Rectangle {
        id: knob

        // Styles
        width: parent.height - 6
        height: width
        radius: width / 2
        y: 3
        x: root.checked ? (root.width - width - 3) : 3
        color: root.checked ? Theme.accentText : Theme.text
        Behavior on x {
            NumberAnimation {
                duration: 120
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggle(!root.checked)
    }
}
