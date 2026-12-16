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
import Quickshell.Io
import qs.modules.power
import qs.modules.bar

ShellRoot {

    Variants {
        model: Quickshell.screens
        Bar {}
    }

    PowerMenu {
        id: power
    }

    IpcHandler {
        target: "power"

        function toggle(): void {
            power.toggle();
        }
    }
}
