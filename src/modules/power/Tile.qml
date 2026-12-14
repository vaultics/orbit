import QtQuick
import qs.config

Column {
    id: root

    // Properties
    property string glyph: ""
    property string label: ""
    property string hotkey: ""
    property bool active: false
    property bool armed: false

    // Signals
    signal hovered
    signal clicked

    // Styles
    width: 120
    spacing: 12

    Rectangle {
        id: button

        // Styles
        width: 104
        height: 104
        anchors.horizontalCenter: parent.horizontalCenter
        radius: root.active || root.armed ? Theme.radiusLg : width / 2
        color: root.armed ? Theme.danger : root.active ? Theme.accent : Theme.surface

        Behavior on radius {
            NumberAnimation {
                duration: 120
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }

        Text {
            anchors.centerIn: parent
            text: root.glyph
            color: root.armed ? Theme.danger : root.active ? Theme.accent : Theme.surface
            font.family: Theme.fontIcon
            font.pixelSize: 40
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.hovered()
            onClicked: root.clicked()
        }
    }

    Column {
        spacing: 6
        anchors.horizontalCenter: parent.horizontalCenter

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            color: Theme.text
            font.family: Theme.fontText
            font.pixelSize: Theme.sizeTitle
            font.weight: Font.DemiBold
        }

        Rectangle {
            width: 26
            height: 26
            radius: 7
            color: Theme.surface
            border.width: 1
            border.color: Theme.divider

            Text {
                anchors.centerIn: parent
                text: root.hotkey.toUpperCase()
                color: Theme.text
                font.family: Theme.fontText
                font.pixelSize: Theme.sizeBody
                font.weight: Font.Medium
            }
        }
    }
}
