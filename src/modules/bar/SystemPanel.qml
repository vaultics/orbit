import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.config
import qs.services
import qs.components

PopupWindow {
    id: root

    required property var bar
    required property Item pill
    property bool shown

    signal dismissed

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
            Brightness.refresh()
        } else {
            grab.active = false
        }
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
