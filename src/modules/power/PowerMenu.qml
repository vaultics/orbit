import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.config
import qs.modules.power // own folder: makes qmlls see Actions as a singleton

PanelWindow {
    id: root

    // Properties
    property bool shown: false
    property int current: 0                 // index of the highlighted tile
    property int chosen: -1                 // index to run after the fade, -1 = none
    readonly property bool dryRun: true     // true: only notify, never run the real command
    readonly property int columns: 4
    readonly property string focusedName: Hyprland.focusedMonitor?.name ?? ""

    visible: root.shown

    // Window: cover the whole screen, above everything
    color: "transparent"
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "power-menu"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function open(): void {
        root.screen = Quickshell.screens.find(s => s.name === root.focusedName) ?? Quickshell.screens[0];
        root.current = 0;
        root.chosen = -1;
        root.shown = true;
    }

    function close(): void {
        root.shown = false;
    }

    function toggle(): void {
        if (root.shown)
            root.close();
        else
            root.open();
    }

}
