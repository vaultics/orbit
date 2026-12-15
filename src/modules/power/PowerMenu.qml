import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.config
import qs.services
import qs.modules.power // own folder: makes qmlls see Actions as a singleton
import Quickshell.Io

PanelWindow {
    id: root

    // Properties
    property bool shown: false
    property int current: 0                 // index of the highlighted tile
    property int armed: -1                  // index waiting for the second press, -1 = none
    property int chosen: -1                 // index to run after the fade, -1 = none
    readonly property int columns: 4
    readonly property string focusedName: Hyprland.focusedMonitor?.name ?? ""

    visible: root.shown || content.opacity > 0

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

    // Functions
    function open(): void {
        root.screen = Quickshell.screens.find(s => s.name === root.focusedName) ?? Quickshell.screens[0];
        root.current = 0;
        root.chosen = -1;
        root.disarm();
        uptimeFile.reload();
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

    function move(step: int): void {
        const count = Actions.list.length;
        root.select((root.current + step + count) % count);
        Sound.play("move");
    }

    // Highlight a tile; leaving the armed one cancels its question
    function select(index: int): void {
        if (index === root.current)
            return;
        root.current = index;
        root.disarm();
    }

    // First press on a tile with a question: ask. Otherwise: run.
    function press(index: int): void {
        root.select(index);
        if (Actions.list[index].ask !== "" && root.armed !== index)
            root.arm(index);
        else
            root.run(index);
    }

    function arm(index: int): void {
        root.armed = index;
        countdown.restart();
        Sound.play("ask");
    }

    function disarm(): void {
        root.armed = -1;
        countdown.stop();
    }

    function run(index: int): void {
        if (!root.shown)
            return;
        countdown.stop();
        root.chosen = index;
        root.close();
    }

    // "Up 1h 22 min", from the seconds in /proc/uptime
    function uptime(): string {
        const minutes = Math.floor(parseFloat(uptimeFile.text()) / 60);
        const hours = Math.floor(minutes / 60);
        return hours > 0 ? "Up %1 h %2 min".arg(hours).arg(minutes % 60) : "Up %1 min".arg(minutes);
    }

    FileView {
        id: uptimeFile
        path: "/proc/uptime"
        blockLoading: true
    }

    // 4 seconds to answer, then the question goes away
    NumberAnimation {
        id: countdown
        target: content
        property: "timeLeft"
        from: 1
        to: 0
        duration: 4000
        onFinished: root.disarm()
    }

    // The fade is over: now run the chosen command
    onVisibleChanged: {
        if (root.visible || root.chosen < 0)
            return;
        const action = Actions.list[root.chosen];
        root.chosen = -1;
        Quickshell.execDetached(Config.dryRun ? ["notify-send", "Power menu", action.label] : action.cmd);
    }

    Item {
        id: content
        property real timeLeft: 1       // 1 -> 0 while a question waits.
        anchors.fill: parent
        opacity: root.shown ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }

        focus: true
        Keys.onEscapePressed: root.armed >= 0 ? root.disarm() : root.close()
        Keys.onLeftPressed: root.move(-1)
        Keys.onRightPressed: root.move(1)
        Keys.onUpPressed: root.move(-root.columns)
        Keys.onDownPressed: root.move(root.columns)
        Keys.onReturnPressed: root.press(root.current)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Home)
                root.select(0);
            else if (event.key === Qt.Key_End)
                root.select(Actions.list.length - 1);
            const index = Actions.list.findIndex(a => a.key === event.text.toLowerCase());
            if (index >= 0 && !event.isAutoRepeat)
                root.press(index);
        }

        // Dim the desktop; a click outside the tiles closes the menu
        Rectangle {
            anchors.fill: parent
            color: Theme.scrim
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }

        Column {
            anchors.centerIn: parent
            spacing: 48

            // The heading: always 80px high, so the tiles never jump
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 552
                height: 80

                Text {
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.armed >= 0 ? Actions.list[root.armed].ask : ""
                    color: Theme.text
                    font.family: Theme.fontText
                    font.pixelSize: Theme.sizeDisplay
                    font.weight: Font.DemiBold
                }

                Text {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.armed >= 0 ? "Press %1 again to go ahead".arg(Actions.list[root.armed].key.toUpperCase()) : root.uptime()
                    color: Theme.textMuted
                    font.family: Theme.fontText
                    font.pixelSize: Theme.sizeTitle
                    font.weight: Font.DemiBold
                }
            }

            Grid {
                anchors.horizontalCenter: parent.horizontalCenter
                columns: root.columns
                spacing: 24

                Repeater {
                    model: Actions.list

                    Tile {
                        required property var modelData
                        required property int index
                        glyph: modelData.glyph
                        label: modelData.label
                        hotkey: modelData.key
                        active: root.current === index
                        onHovered: root.select(index)
                        onClicked: root.press(index)
                        armed: root.armed === index
                        timeLeft: content.timeLeft
                    }
                }
            }

            // Step 12: the hint line goes here
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.armed >= 0 ? "Esc to stay" : "Arrows to choose · Enter to run · Esc to close"
                color: Theme.textMuted
                font.family: Theme.fontText
                font.pixelSize: Theme.sizeBody
            }
        }
    }
}
