import QtQuick
import qs.config
import QtQuick.Shapes

Column {
    id: root

    // Properties
    property string glyph: ""
    property string label: ""
    property string hotkey: ""
    property bool active: false
    property bool armed: false
    property real timeLeft: 1 // 1.0 .. 0.0, how much of the ring is left.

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
            color: root.armed ? Theme.dangerText : root.active ? Theme.accentText : Theme.text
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

        // The countdown: a line around the button, 4px away from it
        Shape {
            anchors.centerIn: parent
            width: 118
            height: 118
            visible: root.armed
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: Theme.danger
                strokeWidth: 3
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                trim.end: root.timeLeft

                // A rounded square, drawn clockwise form the top centre

                PathSvg {
                    path: "M 59 1.5 H 83 A 33.5 33.5 0 0 1 116.5 35 V 83 A 33.5 33.5 0 0 1 83 116.5 H 35 A 33.5 33.5 0 0 1 1.5 83 V 35 A 33.5 33.5 0 0 1 35 1.5 Z"
                }
            }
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
            anchors.horizontalCenter: parent.horizontalCenter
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
