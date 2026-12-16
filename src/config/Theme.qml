pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    // qmlformat off

    // Color: from the wallpaper (Mutagen). The second value is used when the file is missing.
    readonly property color bg:         root.pick("bg", "#111318")
    readonly property color surface:    root.pick("surface", "#272a2f")
    readonly property color text:       root.pick("text", "#e1e2e9")
    readonly property color textMuted:  root.pick("text-muted", "#c3c6cf")
    readonly property color accent:     root.pick("primary", "#a4c9fe")
    readonly property color accentText: root.pick("on-primary", "#00315c")
    readonly property color danger:     root.pick("urgent", "#ffb4ab")
    readonly property color dangerText: root.pick("on-urgent", "#690005")
    readonly property color divider:    root.pick("divider", "#43474e")
    readonly property color scrim:      Qt.alpha(root.bg, 0.5) // the veil behind a fullscreen panel

    // Glass: the look of every panel and bar pill (same as the notification centre)
    readonly property color glass:      Qt.alpha(root.bg, 0.78)
    readonly property color outline:    Qt.alpha(root.divider, 0.8)
    readonly property color control:    Qt.alpha(root.surface, 0.7) // buttons and rows on glass

    // Sizes
    readonly property int sizeClock:    48
    readonly property int sizeDisplay:  40
    readonly property int sizeTitle:    18
    readonly property int sizeSmall:    16
    readonly property int sizeBody:     14
    readonly property int sizeBar:      13

    // Styles
    readonly property int radius:       8 // surface: panels, cards, bar pills
    readonly property int radiusSm:     4 // anything you click: buttons, tiles, chips
    readonly property string fontText:  textFont.status === FontLoader.Ready ? textFont.name : "Google Sans Flex"
    readonly property string fontIcon:  "FiraCode Nerd Font"

    // qmlformat on

    // Find the line "name: #rrggbb" in the file and return its color.
    function pick(name: string, fallback: string): string {
        const found = file.text().match(new RegExp("^\\s*" + name + ":\\s*(#[0-9a-fA-F]{6})", "m"));
        return found ? found[1] : fallback;
    }

    // The text font ships with orbit (assets/fonts, OFL license): no need to install it
    FontLoader {
        id: textFont
        source: Quickshell.shellPath("assets/fonts/GoogleSansFlex.ttf")
    }

    FileView {
        id: file
        path: Config.colorsFile
        blockLoading: true              // read the file before the first frame
        watchChanges: true              // tell us when the file changes...
        onFileChanged: file.reload()    //...then read it again
    }
}
