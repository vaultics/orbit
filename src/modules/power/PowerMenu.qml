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

    property int armed: -1                  // index waiting for the second press, -1 = none
    property int chosen: -1                 // index to run after the fade, -1 = none
    readonly property int columns: 4
    property int current: 0                 // index of the highlighted tile
    readonly property string focusedName: Hyprland.focusedMonitor?.name ?? ""
    property bool shown: false

    function arm(index: int): void {
        root.armed = index
        countdown.restart()
        Sound.play("ask")
    }

    function close(): void {
        root.shown = false
    }

    function disarm(): void {
        root.armed = -1
        countdown.stop()
    }

    function move(step: int): void {
        const count = Actions.list.length
        root.select((root.current + step + count) % count)
        Sound.play("move")
    }

    function open(): void {
        root.screen = Quickshell.screens.find(s => s.name === root.focusedName) ?? Quickshell.screens[0]
        root.current = 0
        root.chosen = -1
        root.disarm()
        uptimeFile.reload()
        root.shown = true
    }

    // First press on a tile with a question: ask. Otherwise: run.
    function press(index: int): void {
        root.select(index)
        if (Actions.list[index].ask !== "" && root.armed !== index)
            root.arm(index)
        else
            root.run(index)
    }

    function run(index: int): void {
        if (!root.shown)
            return
        countdown.stop()
        root.chosen = index
        root.close()
    }

    // Highlight a tile; leaving the armed one cancels its question
    function select(index: int): void {
        if (index === root.current)
            return
        root.current = index
        root.disarm()
    }

    function toggle(): void {
        if (root.shown)
            root.close()
        else
            root.open()
    }

    // "Up 1h 22 min", from the seconds in /proc/uptime
    function uptime(): string {
        const minutes = Math.floor(parseFloat(uptimeFile.text()) / 60)
        const hours = Math.floor(minutes / 60)
        return hours > 0 ? "Up %1 h %2 min".arg(hours).arg(minutes % 60) : "Up %1 min".arg(minutes)
    }

    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "power-menu"
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    anchors.top: true
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: root.shown || content.opacity > 0

    // The fade is over: now run the chosen command
    onVisibleChanged: {
        if (root.visible || root.chosen < 0)
            return
        const action = Actions.list[root.chosen]
        root.chosen = -1
        Quickshell.execDetached(Config.dryRun ? ["notify-send", "Power menu", action.label] : action.cmd)
    }

    FileView {
        id: uptimeFile

        blockLoading: true
        path: "/proc/uptime"
    }

    // 4 seconds to answer, then the question goes away
    NumberAnimation {
        id: countdown

        duration: 4000
        from: 1
        property: "timeLeft"
        target: content
        to: 0

        onFinished: root.disarm()
    }

    Item {
        id: content

        property real timeLeft: 1       // 1 -> 0 while a question waits.

        anchors.fill: parent
        focus: true
        opacity: root.shown ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }

        Keys.onDownPressed: root.move(root.columns)
        Keys.onEscapePressed: root.armed >= 0 ? root.disarm() : root.close()
        Keys.onLeftPressed: root.move(-1)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Home)
                root.select(0)
            else if (event.key === Qt.Key_End)
                root.select(Actions.list.length - 1)
            const index = Actions.list.findIndex(a => a.key === event.text.toLowerCase())
            if (index >= 0 && !event.isAutoRepeat)
                root.press(index)
        }
        Keys.onReturnPressed: root.press(root.current)
        Keys.onRightPressed: root.move(1)
        Keys.onUpPressed: root.move(-root.columns)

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
                height: 80
                width: 552

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    color: Theme.text
                    font.family: Theme.fontText
                    font.pixelSize: Theme.sizeDisplay
                    font.weight: Font.DemiBold
                    text: root.armed >= 0 ? Actions.list[root.armed].ask : ""
                }

                Text {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: Theme.textMuted
                    font.family: Theme.fontText
                    font.pixelSize: Theme.sizeTitle
                    font.weight: Font.DemiBold
                    text: root.armed >= 0 ? "Press %1 again to go ahead".arg(Actions.list[root.armed].key.toUpperCase()) : root.uptime()
                }
            }

            Grid {
                anchors.horizontalCenter: parent.horizontalCenter
                columns: root.columns
                spacing: 24

                Repeater {
                    model: Actions.list

                    Tile {
                        required property int index
                        required property var modelData

                        active: root.current === index
                        armed: root.armed === index
                        glyph: modelData.glyph
                        hotkey: modelData.key
                        label: modelData.label
                        timeLeft: content.timeLeft

                        onClicked: root.press(index)
                        onHovered: root.select(index)
                    }
                }
            }

            // Step 12: the hint line goes here
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: Theme.textMuted
                font.family: Theme.fontText
                font.pixelSize: Theme.sizeBody
                text: root.armed >= 0 ? "Esc to stay" : "Arrows to choose · Enter to run · Esc to close"
            }
        }
    }
}
