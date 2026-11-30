// Default sink volume on the Windows-like winvol scale, plus mute state.
// Phase 2 reads it from `winvol watch`; phase 3 moves it onto PipeWire.
// All writes go through winvol/wpctl so there is one write path.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property bool ready: false
    property int percent: 0
    property bool muted: false

    function up(step) { Quickshell.execDetached([Commands.winvol, "up", String(step)]); }
    function down(step) { Quickshell.execDetached([Commands.winvol, "down", String(step)]); }
    function toggleMute() { Quickshell.execDetached([Commands.wpctl, "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]); }

    Process {
        id: watch
        running: true
        command: [Commands.winvol, "watch"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const s = JSON.parse(line);
                    root.percent = s.percentage;
                    root.muted = s.class === "muted";
                    root.ready = true;
                } catch (e) {}
            }
        }
        onExited: restart.start()
    }

    Timer { id: restart; interval: 1000; onTriggered: watch.running = true }
}
