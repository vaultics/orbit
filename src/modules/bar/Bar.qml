import QtQuick
import Quickshell
import Quickshell.Wayland

// Bar: three groups of pills along the top of one screen.
PanelWindow {
    id: root

    // Variants gives each copy its screen here.
    required property var modelData
    screen: root.modelData

    color: "transparent"
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: 46                  // 10px gap + 36px Pills
    WlrLayershell.namespace: "orbit-bar"

    // Left: workspaces
    Workspaces {
        x: 16
        y: 10
        screenName: root.modelData.name
    }

    // Centre: date and time.
    Clock {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 10
    }

    // Right: tray, bell, status
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 16
        y: 10
        spacing: 8

        Tray {}
        Bell {}
        Status {}
    }
}
