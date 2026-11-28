import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.config
import qs.components
import qs.modules.power // own folder: makes qmlls see Actions as a singleton

PanelWindow {
    id: powerPanel
    implicitWidth: powColumn.implicitWidth + 50
    implicitHeight: powColumn.implicitHeight + 50
    color: "transparent"


    Rectangle {
        anchors.fill: parent
        color: Theme.bg
        radius: Theme.radius

        ColumnLayout {
            id: powColumn
            anchors.centerIn: parent
            spacing: 8

            Repeater {
                model: Actions.list

                Button {
                    required property var modelData
                    required property var index
                    Layout.fillWidth: true
                    text: (index + 1) + " " + modelData.label
                    onClicked: Quickshell.execDetached(modelData.cmd)
                    primary: modelData.isPrimary === true
                }
            }
        }
    }
}
