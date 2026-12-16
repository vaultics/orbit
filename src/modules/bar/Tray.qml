import QtQuick
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.components

// Tray: the icons apps put in the system tray (KeePassXS, fcitx5,...)
Pill {
    id: root

    visible: SystemTray.items.values.length > 0
    padLeft: 12
    padRight: 12
    spacing: 8

    Repeater {
        model: SystemTray.items

        IconImage {
            id: icon

            required property var modelData

            anchors.verticalCenter: parent.verticalCenter
            implicitSize: 18
            source: icon.modelData.icon

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton)
                        icon.modelData.activate();
                    else
                        icon.modelData.secondaryActivate();
                }
            }
        }
    }
}
