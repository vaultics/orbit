import QtQuick
import Quickshell
import qs.config
import qs.components

PanelWindow {
    id: win
    implicitWidth: 400
    implicitHeight: clockContainer.implicitHeight + 48
    color: "transparent"

    property string now: "--:--:--"
    property string today: ""
    property int seconds: 0
    property bool showDate: true

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const d = new Date();
            win.now = Qt.formatDateTime(d, "HH:mm:ss");
            win.today = Qt.formatDateTime(d, "dddd, dd/MM/yyyy");
            win.seconds = d.getSeconds();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        radius: Theme.radius

        Column {
            id: clockContainer
            anchors.centerIn: parent
            spacing: 8

            Text {
                id: clock
                anchors.horizontalCenter: parent.horizontalCenter
                text: win.now
                color: win.seconds % 2 ? Theme.text : Theme.accent
                font.pixelSize: Theme.sizeClock
                height: clockMetrics.ascent
            }

            FontMetrics {
                id: clockMetrics
                font: clock.font
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: win.today
                color: Theme.textMuted
                font.pixelSize: Theme.sizeSmall
                visible: win.showDate
            }

            Row {
                spacing: 8
                anchors.horizontalCenter: parent.horizontalCenter

                Button {
                    primary: true
                    text: "Toggle date"
                    onClicked: win.showDate = !win.showDate
                }

                Button {
                    text: "Quit"
                    onClicked: Qt.quit()
                }
            }
        }
    }
}
