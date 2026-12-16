import QtQuick
import qs.config

// Pill: one island of the bar. What you write inside Pill {} goes into its Row.
Rectangle {
    id: root

    // Children written inside Pill {} go into the Row below
    default property alias content: row.data
    property alias spacing: row.spacing

    property bool open: false // its panel is open: lighter, with an accent outline.
    property int padLeft: 14
    property int padRight: 14

    signal clicked
    signal rightClicked

    implicitWidth: row.implicitWidth + root.padLeft + root.padRight
    implicitHeight: 36
    radius: Theme.radius
    color: root.open || mouse.containsMouse ? Qt.alpha(Theme.surface, 0.9) : Theme.glass
    border.width: 1
    border.color: root.open ? Qt.alpha(Theme.accent, 0.55) : Theme.outline

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.RightButton ? root.rightClicked() : root.clicked()
    }

    Row {
        id: row
        x: root.padLeft
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
    }
}
