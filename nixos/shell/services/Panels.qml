// Shell panel state shared by the bar, the OSD and the control centre.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root

    // Set by the control centre.
    property bool controlCentreOpen: false
    property var controlCentreScreen: null
    property string openedFrom: ""       // "clock" | "volume" | "battery" | "ipc"

    // Ask the control centre to toggle on `screen`; `from` names the bar
    // module that gets the active pill.
    signal controlCentreRequested(var screen, string from)

    function toggleControlCentre(screen, from) {
        controlCentreRequested(screen, from);
    }

    // The screen whose Hyprland monitor has focus. Reads each screen's own
    // monitor object; Hyprland.focusedMonitor can dangle in Quickshell 0.2.1.
    function focusedScreen() {
        for (const s of Quickshell.screens) {
            const m = Hyprland.monitorFor(s);
            if (m && m.focused)
                return s;
        }
        return Quickshell.screens[0];
    }
}
