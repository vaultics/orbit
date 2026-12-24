import QtQuick
import Quickshell
import Quickshell.Wayland

// Bar: three groups of pills along the top of one screen.
PanelWindow {
    id: root

    // Variants gives each copy its screen here.
    required property var modelData
    property string panel: ""

    // Function
    function toggle(name: string): void {
        root.panel = root.panel === name ? "" : name
    }

    WlrLayershell.namespace: "orbit-bar"
    anchors.left: true
    anchors.right: true
    anchors.top: true
    color: "transparent"
    implicitHeight: 46                  // 10px gap + 36px Pills
    screen: root.modelData

    // Left: workspaces
    Workspaces {
        screenName: root.modelData.name
        x: 16
        y: 10
    }

    // Centre: date and time.
    Clock {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 10
    }

    // Right: recording, tray, bell, status
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 16
        spacing: 8
        y: 10

        Recorder {}

        Tray {}

        Bell {}

        Status {
            id: status

            open: root.panel === "system"

            onClicked: root.toggle("system")
        }
    }

    SystemPanel {
        bar: root
        pill: status
        shown: root.panel === "system"

        onDismissed: root.panel = ""
    }
}
