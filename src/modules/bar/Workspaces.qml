import QtQuick
import Quickshell.Hyprland
import qs.config
import qs.components

// Workspace: one dot per workspace of this screen.
// Long accent dot = the one you see, bright dot = has windows, faint dot = empty.
Pill {
    id: root

    // The screen of the bar that holds this pill
    required property string screenName

    padLeft: 16
    padRight: 16
    spacing: 8

    Repeater {
        model: Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor?.name === root.screenName)

        Rectangle {
            id: dot

            readonly property bool busy: dot.modelData.toplevels.values.length > 0
            required property var modelData
            readonly property bool shown: dot.modelData.active

            anchors.verticalCenter: parent.verticalCenter
            color: dot.shown ? Theme.accent : dot.busy ? Theme.text : Qt.alpha(Theme.textMuted, 0.35)
            height: dot.shown || dot.busy ? 8 : 6
            radius: height / 2
            width: dot.shown ? 22 : dot.busy ? 8 : 6

            Behavior on width {
                NumberAnimation {
                    duration: 150
                }
            }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor

                onClicked: dot.modelData.activate()
            }
        }
    }
}
