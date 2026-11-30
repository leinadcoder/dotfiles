// Night light through hyprsunset, with the same scripts as Super+R /
// Super+Shift+R (night-light.nix). While off, hyprsunset reports its
// neutral temperature, so `on` is simply "warmer than neutral".
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property int temperature: Commands.nightLightNeutral
    readonly property bool on: temperature < Commands.nightLightNeutral

    function refresh() { if (!query.running) query.running = true; }

    function toggle() {
        Quickshell.execDetached([on ? Commands.nightLightOff : Commands.nightLightOn]);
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

    Timer { id: recheck; interval: 400; onTriggered: root.refresh() }

    Component.onCompleted: refresh()
}
