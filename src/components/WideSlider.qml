import QtQuick
import qs.config

Rectangle {
    id: root

    // Properties
    property string icon: ""
    readonly property real level: Math.max(0, Math.min(1, root.value))
    property real value: 0         // 0.0 ... 1.0

    signal moved(real value)

    // Styles
    color: Theme.control
    implicitHeight: 36
    implicitWidth: 300
    radius: Theme.radiusSm

    // Child components
    Text {
        id: label

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.textMuted
        font.family: Theme.fontText
        font.pixelSize: Theme.sizeBar
        font.weight: Font.Medium
        text: Math.round(root.value * 100) + "%"
    }

    Rectangle {
        id: fill

        clip: true
        color: Theme.accent
        height: parent.height
        radius: parent.radius
        width: Math.max(44, root.width * root.level)

        Text {
            color: Theme.accentText
            font: label.font
            text: label.text
            x: label.x
            y: label.y
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.accentText
        font.family: Theme.fontIcon
        font.pixelSize: 16
        text: root.icon
        x: 10
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        color: mouse.pressed ? Theme.textMuted : Theme.accentText
        height: 18
        radius: 1.5
        width: mouse.pressed ? 4 : 3
        x: fill.width - width - 6
    }

    MouseArea {
        id: mouse

        function pick(x: real): void {
            root.moved(Math.max(0, Math.min(1, (x + 8) / root.width)))
        }

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor

        onPositionChanged: mouse => pick(mouse.x)
        onPressed: mouse => pick(mouse.x)
        onWheel: wheel => root.moved(Math.max(0, Math.min(1, root.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
