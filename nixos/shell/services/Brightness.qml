// Laptop panel backlight through brightnessctl. Only offered while an
// internal panel (eDP) is on; external monitors have no backlight here.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property bool hasBacklight: false
    property int percent: 0
    readonly property bool available: hasBacklight
        && Quickshell.screens.some(s => s.name.startsWith("eDP"))

    function refresh() { if (!query.running) query.running = true; }

    // Never 0%: that turns the panel black.
    function set(p) {
        const v = Math.max(1, Math.min(100, Math.round(p)));
        percent = v;
        Quickshell.execDetached([Commands.brightnessctl, "-q", "-c", "backlight", "set", v + "%"]);
    }

    // `-m` prints "device,class,current,percent%,max".
    Process {
        id: query
        command: [Commands.brightnessctl, "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split("\n")[0].split(",");
                root.hasBacklight = f.length >= 5;
                if (root.hasBacklight) root.percent = parseInt(f[3]);
            }
        }
    }

    Component.onCompleted: refresh()
}
