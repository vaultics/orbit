// The ONE entry file of this shell. Run: qs -p ~/Documents/personal/orbit/src
// It only lists the panels; each panel lives in modules/<name>/.
// While learning: keep only the panel you are working on, comment out the others.
//
// Imports use the "qs." prefix = this folder (src/):
//   qs.config      -> config/      (Theme: colors, sizes)
//   qs.components  -> components/  (Button, Slider, Toggle: draw only)
//   qs.services    -> services/    (Audio, Network: data only)
//   qs.modules.x   -> modules/x/   (one folder per panel)
import QtQuick
import Quickshell
import qs.modules.clock
import qs.modules.power
import qs.modules.control
import Quickshell.Io

ShellRoot {
    // ClockPanel {}    // lessons 1-4
    // PowerPanel {}    // lesson 5
    ControlPanel {
        id: panel
    }     // lesson 6

    IpcHandler {
        target: "control"

        function toggle(): void {
            panel.shown = !panel.shown;
        }

        function open(): void {
            panel.shown = true
        }

        function close(): void {
            panel.shown = false
        }
    }
}
