// Default sink volume on the Windows-like winvol scale, plus mute state.
//
// Reads come from PipeWire. PwNodeAudio.volume(s) is the cube root of
// PipeWire's linear channel volume, i.e. exactly what pactl shows as a
// percentage / 100, so the Windows percentage is the inverse of winvol's
// curve:  win = 100 * system^(1/exponent), rounded like winvol's awk.
//
// Every write goes through winvol (set/up/down) or wpctl (mute), so the
// shell and the keybinds share one write path.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs
import qs.components

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool ready: !!sink && sink.ready && !!sink.audio

    // First channel, as winvol reads it; fall back to the average.
    readonly property real system: !ready ? 0
        : sink.audio.volumes.length > 0 ? sink.audio.volumes[0]
        : sink.audio.volume
    readonly property int percent: system <= 0 ? 0
        : Math.floor(100 * Math.pow(system, 1 / Audio.exponent) + 0.5)
    readonly property bool muted: ready && sink.audio.muted
    readonly property string sinkName: !sink ? ""
        : sink.description || sink.nickname || sink.name

    // Headphones or a headset: a Bluetooth headset (form factor) or the jack
    // (active port), the same rule winvol used for Waybar's icon.
    property bool headphones: false

    // The volume icon everywhere (bar, OSD, control centre). Muted
    // headphones keep the headphones icon; callers dim it.
    readonly property string icon: headphones ? Icons.headphones
        : muted ? Icons.speakerMuted
        : percent === 0 ? Icons.speakerOff
        : percent < 50 ? Icons.speaker
        : Icons.speakerHigh

    // Emitted when the volume or mute state of the same sink changes after
    // it has settled: not at startup and not while switching sinks.
    signal adjusted()

    function set(win) { Quickshell.execDetached([Commands.winvol, "set", String(Math.round(win))]); }
    function up(step) { Quickshell.execDetached([Commands.winvol, "up", String(step)]); }
    function down(step) { Quickshell.execDetached([Commands.winvol, "down", String(step)]); }
    function toggleMute() { Quickshell.execDetached([Commands.wpctl, "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]); }

    // Bind the sink so its audio properties are live.
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }

    property bool armed: false

    onSinkChanged: { armed = false; settle.restart(); checkOutput(); }
    onReadyChanged: { armed = false; settle.restart(); }
    onPercentChanged: if (armed) adjusted()
    onMutedChanged: if (armed) adjusted()

    // ---- Headphones ---------------------------------------------------------
    // PwNode doesn't expose the active port, so ask pactl when the default
    // sink changes and on every sink/card event (plugging the jack switches
    // the port).
    function checkOutput() { outputTimer.restart(); }

    Timer {
        id: outputTimer
        interval: 250
        onTriggered: if (!outputQuery.running) outputQuery.running = true
    }

    Process {
        id: outputQuery
        command: [Commands.pactl, "--format=json", "list", "sinks"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const name = root.sink ? root.sink.name : "";
                    const s = JSON.parse(text).find(x => x.name === name);
                    const hint = s ? (s.active_port ?? "") + " " + (s.properties?.["device.form_factor"] ?? "") : "";
                    root.headphones = /headphone|headset|hands-free/.test(hint);
                } catch (e) {
                    root.headphones = false;
                }
            }
        }
    }

    // Dies with the shell (see Commands.setpriv).
    Process {
        id: outputEvents
        running: true
        command: [Commands.setpriv, "--pdeathsig", "TERM", "--", Commands.pactl, "subscribe"]
        stdout: SplitParser {
            onRead: line => {
                if (/ on (sink|card|server) /.test(line + " "))
                    root.checkOutput();
            }
        }
        onExited: outputRetry.start()
    }

    Timer { id: outputRetry; interval: 2000; onTriggered: outputEvents.running = true }

    Component.onCompleted: checkOutput()

    Timer {
        id: settle
        interval: 500
        onTriggered: root.armed = root.ready
    }
}
