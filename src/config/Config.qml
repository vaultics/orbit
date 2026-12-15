pragma Singleton
import QtQuick
import Quickshell

// Config: every path and switch of orbit in one place. Other files read Config.x
// instead of building paths or keeping their own flags.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")

    // qmlformat off
    // Paths
    readonly property string binDir:        Quickshell.shellPath("scripts/")        // sleep-now, force-quit (shipped with orbit); ends with /
    readonly property string colorsFile:    root.home + "/.config/rofi/colors.rasi" // written by Matugen

    // Switches
    readonly property bool dryRun:          false       // true: the power menu only notifies, runs nothing
    readonly property bool sounds:          true
    readonly property real soundVolume:     0.5         // 0.0 .. 1.0, on top of the system volume
    // qmlformat on
}
