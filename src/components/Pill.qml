import QtQuick
import qs.config

// Pill: one island of the bar. What you write inside Pill {} goes into its Row.
Rectangle {
    id: root

    // Children written inside Pill {} go into the Row below
    default property alias content: row.data
    property bool open: false // its panel is open: lighter, with an accent outline.
    property int padLeft: 14
    property int padRight: 14
    property alias spacing: row.spacing

    signal clicked
    signal rightClicked

    border.color: root.open ? Qt.alpha(Theme.accent, 0.55) : Theme.outline
    border.width: 1
    color: root.open || mouse.containsMouse ? Qt.alpha(Theme.surface, 0.9) : Theme.glass
    implicitHeight: 36
    implicitWidth: row.implicitWidth + root.padLeft + root.padRight
    radius: Theme.radius

    MouseArea {
        id: mouse

        acceptedButtons: Qt.LeftButton | Qt.RightButton
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        hoverEnabled: true

        onClicked: mouse => mouse.button === Qt.RightButton ? root.rightClicked() : root.clicked()
    }

    Row {
        id: row

        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        x: root.padLeft
    }
}
