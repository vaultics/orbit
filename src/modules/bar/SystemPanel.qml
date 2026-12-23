import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config
import qs.services
import qs.components

PopupWindow {
    id: root

    required property var bar
    property bool hasSettings: false
    required property Item pill
    // TEMPORARY (with hasSettings and settingsCheck): the Settings panel lives in the dotfiles,
    // not in orbit, so its button shows only where it exists. Remove once orbit has its own
    // Settings.
    readonly property string settingsApp: Quickshell.env("HOME") + "/.local/bin/settings"
    property bool shown

    signal dismissed

    // Functions
    function uptime(): string {
        const minutes = Math.floor(parseFloat(uptimeFile.text()) / 60)
        const hours = Math.floor(minutes / 60)
        return hours > 0 ? "Up %1 h %2 min".arg(hours).arg(minutes % 60) : "Up %1 min".arg(minutes)
    }

    anchor.edges: Edges.Bottom | Edges.Right
    anchor.gravity: Edges.Bottom | Edges.Left
    anchor.item: root.pill
    color: "transparent"
    implicitHeight: card.height + card.y
    implicitWidth: 380
    visible: root.shown

    onVisibleChanged: {
        if (root.visible) {
            arm.start()

            // Brightness
            Brightness.refresh()

            // Awake
            Awake.refresh()

            // Uptime information
            uptimeFile.reload()

            // NightLight
            NightLight.refresh()
        } else {
            grab.active = false
        }
    }

    // test -x prints nothing: exit code 0 means the file is there and runs
    Process {
        id: settingsCheck

        command: ["test", "-x", root.settingsApp]
        running: true

        onExited: code => root.hasSettings = code === 0
    }

    FileView {
        id: uptimeFile

        blockLoading: true
        path: "/proc/uptime"
    }

    HyprlandFocusGrab {
        id: grab

        windows: [root, root.bar]

        onCleared: root.dismissed()
    }

    Timer {
        id: arm

        interval: 50

        onTriggered: grab.active = root.visible
    }

    Rectangle {
        id: card

        border.color: Theme.outline
        border.width: 1
        color: Theme.glass
        implicitHeight: layout.implicitHeight + 32
        radius: Theme.radius
        width: parent.width
        y: 8

        ColumnLayout {
            id: layout

            spacing: 12
            width: parent.width - 32
            x: 16
            y: 16

            RowLayout {
                spacing: 8

                ToggleTile {
                    detail: !Network.wifiOn ? "Off" : Network.connected ? Network.ssid : "Not connected"
                    icon: "\u{f0928}"
                    on: Network.wifiOn
                    title: "Wi-Fi"

                    onClicked: Network.setWifi(!Network.wifiOn)
                }

                ToggleTile {
                    detail: !Bluetooth.on ? "Off" : Bluetooth.connected ? "Connected" : "No devices"
                    icon: "\u{f00af}"
                    on: Bluetooth.on
                    title: "Bluetooth"

                    onClicked: Bluetooth.setOn(!Bluetooth.on)
                }
            }

            WideSlider {
                Layout.fillWidth: true
                icon: Audio.muted ? "\u{f075f}" : "\u{f057e}"
                value: Audio.volume

                onMoved: v => Audio.setVolume(v)
            }

            WideSlider {
                Layout.fillWidth: true
                icon: "\u{f00e0}"
                value: Brightness.value
                // hidden: if no laptop screen on.
                visible: Brightness.available

                onMoved: v => Brightness.set(v)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                QuickButton {
                    icon: "\u{f009b}"
                    label: "Silence"
                    on: Notifications.dnd

                    onClicked: Notifications.setDnd(!Notifications.dnd)
                }

                QuickButton {
                    icon: "\u{f0176}"
                    label: "Awake"
                    on: Awake.on

                    onClicked: Awake.toggle()
                }

                QuickButton {
                    icon: "\u{f0594}"
                    label: "Night light"
                    on: NightLight.on

                    onClicked: NightLight.toggle()
                }

                QuickButton {
                    icon: Audio.micMuted ? "\u{f036d}" : "\u{f036c}"
                    label: "Mic"
                    on: !Audio.micMuted

                    onClicked: Audio.setMicMuted(!Audio.micMuted)
                }
            }

            RowLayout {
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    color: Theme.textMuted
                    font.family: Theme.fontText
                    font.pixelSize: Theme.sizeBar
                    text: (Battery.present ? Battery.percent + "% · " : "") + root.uptime()
                }

                IconButton {
                    icon: "\u{f0493}"
                    visible: root.hasSettings

                    onClicked: {
                        root.dismissed()
                        Quickshell.execDetached([root.settingsApp])
                    }
                }

                IconButton {
                    fill: Theme.danger
                    icon: "\u23fb"
                    ink: Theme.dangerText

                    onClicked: {
                        root.dismissed()
                        Quickshell.execDetached(["qs", "ipc", "-p", Quickshell.shellPath(""), "call", "power", "toggle"])
                    }
                }
            }
        }
    }

    component QuickButton: Rectangle {
        id: quick

        property string icon
        property string label
        property bool on

        signal clicked

        Layout.fillWidth: true
        color: quick.on ? Theme.accent : Theme.control
        implicitHeight: 64
        radius: Theme.radiusSm

        Column {
            anchors.centerIn: parent
            spacing: 4

            // Icon
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: quick.on ? Theme.accentText : Theme.text
                font.family: Theme.fontIcon
                font.pixelSize: 18
                text: quick.icon
            }

            // Label
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: quick.on ? Theme.accentText : Theme.text
                font.family: Theme.fontText
                font.pixelSize: 12
                text: quick.label
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor

            onClicked: quick.clicked()
        }
    }

    component ToggleTile: Rectangle {
        id: tile

        property string detail
        property string icon
        property bool on
        property string title

        signal clicked

        Layout.fillWidth: true
        color: tile.on ? Theme.accent : Theme.control
        implicitHeight: 60
        radius: Theme.radiusSm

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10
            x: 14

            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: tile.on ? Theme.accentText : Theme.text
                font.family: Theme.fontIcon
                font.pixelSize: 20
                text: tile.icon
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    color: tile.on ? Theme.accentText : Theme.text
                    font.family: Theme.fontText
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    text: tile.title
                }

                Text {
                    color: tile.on ? Theme.accentText : Theme.textMuted
                    font.family: Theme.fontText
                    font.pixelSize: 12
                    text: tile.detail
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor

            onClicked: tile.clicked()
        }
    }
}
