import QtQuick
import qs.config
import QtQuick.Shapes

Column {
    id: root

    property bool active: false
    property bool armed: false
    property string glyph: ""
    property string hotkey: ""
    property string label: ""
    property real timeLeft: 1 // 1.0 .. 0.0, how much of the ring is left.

    signal clicked
    signal hovered

    spacing: 12
    width: 120

    Rectangle {
        id: button

        anchors.horizontalCenter: parent.horizontalCenter
        border.color: root.armed ? Theme.danger : root.active ? Theme.accent : Theme.outline
        border.width: 1
        color: root.armed ? Theme.danger : root.active ? Theme.accent : Theme.glass
        height: 104
        radius: Theme.radiusSm
        width: 104

        Behavior on color {
            ColorAnimation {
                duration: 120
            }
        }

        Text {
            anchors.centerIn: parent
            color: root.armed ? Theme.dangerText : root.active ? Theme.accentText : Theme.text
            font.family: Theme.fontIcon
            font.pixelSize: 40
            text: root.glyph
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true

            onClicked: root.clicked()
            onEntered: root.hovered()
        }

        // The countdown: a line around the button, 4px away from it
        Shape {
            anchors.centerIn: parent
            height: 118
            preferredRendererType: Shape.CurveRenderer
            visible: root.armed
            width: 118

            ShapePath {
                capStyle: ShapePath.RoundCap
                fillColor: "transparent"
                strokeColor: Theme.danger
                strokeWidth: 3
                trim.end: root.timeLeft

                // A rounded square, drawn clockwise form the top centre

                PathSvg {
                    path: "M 59 1.5 H 107 A 9.5 9.5 0 0 1 116.5 11 V 107 A 9.5 9.5 0 0 1 107 116.5 H 11 A 9.5 9.5 0 0 1 1.5 107 V 11 A 9.5 9.5 0 0 1 11 1.5 Z"
                }
            }
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: Theme.text
            font.family: Theme.fontText
            font.pixelSize: Theme.sizeTitle
            font.weight: Font.DemiBold
            text: root.label
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            border.color: Theme.outline
            border.width: 1
            color: Theme.control
            height: 26
            radius: Theme.radiusSm
            width: 26

            Text {
                anchors.centerIn: parent
                color: Theme.text
                font.family: Theme.fontText
                font.pixelSize: Theme.sizeBody
                font.weight: Font.Medium
                text: root.hotkey.toUpperCase()
            }
        }
    }
}
