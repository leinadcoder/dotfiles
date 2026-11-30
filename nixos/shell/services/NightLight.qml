// Night light through hyprsunset (the same commands as Super+R / Super+Shift+R).
// hyprsunset reports 6000 K when no filter is applied.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    readonly property int warm: 3500
    readonly property int neutral: 6000
    property int temperature: neutral
    readonly property bool on: temperature < neutral

    function refresh() { if (!query.running) query.running = true; }

    function toggle() {
        if (on) {
            Quickshell.execDetached([Commands.hyprctl, "hyprsunset", "identity"]);
            temperature = neutral;
        } else {
            Quickshell.execDetached([Commands.hyprctl, "hyprsunset", "temperature", String(warm)]);
            temperature = warm;
        }
        recheck.restart();
    }

    Process {
        id: query
        command: [Commands.hyprctl, "hyprsunset", "temperature"]
        stdout: StdioCollector {
            onStreamFinished: {
                const t = parseInt(text);
                if (!isNaN(t)) root.temperature = t;
            }
        }
    }

    Timer { id: recheck; interval: 500; onTriggered: root.refresh() }

    Component.onCompleted: refresh()
}
