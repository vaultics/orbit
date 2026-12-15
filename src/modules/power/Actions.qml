pragma Singleton
import QtQuick
import Quickshell
import qs.config

Singleton {
    id: root

    readonly property string bin: Config.binDir

    // glyph: Nerd Font icon. key: the letter that runs the tile.
    // ask: the question shown first; a tile without it runs at once.
    readonly property var list: [
        {
            label: "Lock",
            glyph: "\u{f033e}",
            key: "l",
            ask: "",
            cmd: ["loginctl", "lock-session"]
        },
        {
            label: "Suspend",
            glyph: "\u{f0f65}",
            key: "u",
            ask: "",
            cmd: [root.bin + "sleep-now"]
        },
        {
            label: "Hibernate",
            glyph: "\u{f0717}",
            key: "h",
            ask: "",
            cmd: ["systemctl", "hibernate"]
        },
        {
            label: "Force quit",
            glyph: "\u{f015c}",
            key: "f",
            ask: "Close windows outside workspace 1?",
            cmd: [root.bin + "force-quit"]
        },
        {
            label: "Logout",
            glyph: "\u{f0343}",
            key: "e",
            ask: "Log out now?",
            cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"]
        },
        {
            label: "Reboot",
            glyph: "\u{f0709}",
            key: "r",
            ask: "Reboot now?",
            cmd: ["systemctl", "reboot"]
        },
        {
            label: "Shutdown",
            glyph: "\u{f0425}",
            key: "s",
            ask: "Shut down now?",
            cmd: ["systemctl", "poweroff"]
        },
        {
            label: "BIOS",
            glyph: "\u{f061a}",
            key: "b",
            ask: "Reboot into BIOS?",
            cmd: ["systemctl", "reboot", "--firmware-setup"]
        }
    ]
}
