import QtQuick
import qs.config

// Slider: a horizontal bar. It never changes its own value:
// it only reports where the user want it (signal moved), the owner decides.

Rectangle {
    id: root

    property bool dimmed: false     // only the look: still draggable.

    property real value: 0          // 0.0 .. 1.0, set by the owner.

    signal moved(real value)        // "the user wants this value".

    color: Qt.lighter(Theme.bg, 1.6)
    implicitHeight: 8
    implicitWidth: 240
    radius: height / 2

    Rectangle {
        // The filled part.
        id: slide

        color: root.dimmed ? Theme.textMuted : Theme.accent
        height: parent.height
        radius: parent.radius
        width: root.width * root.value

        Behavior on width {
            NumberAnimation {
                duration: 120
            }
        }
    }

    Rectangle {
        id: knob

        anchors.verticalCenter: parent.verticalCenter
        color: slide.color
        height: 16
        radius: width / 2
        width: 16
        x: slide.width - width / 2 // x = left edge, relative to the bar.
    }

    MouseArea {
        function pick(x: real): void {
            // x counts from the grab area's edge, 8px left of the bar.
            root.moved(Math.max(0, Math.min(1, (x - 8) / root.width)))
        }

        anchors.fill: parent
        anchors.margins: -8     // a bigger grab area than the thin 8px
        cursorShape: Qt.PointingHandCursor

        onPositionChanged: mouse => pick(mouse.x)
        onPressed: mouse => pick(mouse.x)
    }
}
