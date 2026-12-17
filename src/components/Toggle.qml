import QtQuick
import qs.config

Rectangle {
    id: root

    property bool checked: false

    signal toggle(bool checked)

    color: checked ? Theme.accent : Qt.lighter(Theme.bg, 1.6)
    implicitHeight: 24
    implicitWidth: 44
    radius: height / 2

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    Rectangle {
        id: knob

        color: root.checked ? Theme.accentText : Theme.text
        height: width
        radius: width / 2
        width: parent.height - 6
        x: root.checked ? (root.width - width - 3) : 3
        y: 3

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
