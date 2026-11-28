import QtQuick
import qs.config

// Slider: a horizontal bar. It never changes its own value:
// it only reports where the user want it (signal moved), the owner decides.

Rectangle {
    id: root

    // Property
    property real value: 0      // 0.0 .. 1.0, set by the owner.
    signal moved(real value)    // "the user wants this value.
    property bool dimmed: false

    // Styles
    implicitWidth: 240
    implicitHeight: 8
    radius: height / 2
    color: dimmed ? Theme.textMuted : Qt.lighter(Theme.bg, 1.6)

    Rectangle {
        // the filled part.
        id: slide
        width: root.width * root.value
        height: parent.height
        radius: parent.radius
        color: root.dimmed ? root.color : Theme.accent
    }

    Rectangle {
        id: knob
        width: 16
        height: 16
        radius: width / 2
        color: slide.color
        anchors.verticalCenter: parent.verticalCenter
        x: root.width * root.value - width / 2  // x = left edge, relative to the bar.
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -8     // a bigger grab area than the thin 8px
        cursorShape: Qt.PointingHandCursor

        function pick(x: real): void {
            // x counts from the grab area's edge, 8px left of the bar.
            if (!root.dimmed) {
                root.moved(Math.max(0, Math.min(1, (x - 8) / root.width)));
            }
        }

        onPressed: mouse => pick(mouse.x)
        onPositionChanged: mouse => pick(mouse.x)
    }
}
