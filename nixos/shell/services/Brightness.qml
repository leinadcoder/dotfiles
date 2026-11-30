// Brightness per screen: the laptop panel through brightnessctl, external
// monitors through DDC/CI (ddcutil, VCP feature 0x10). A monitor shows up
// only if it answers DDC/CI (enabled in its own menu on some models).
//
// `qs ipc call brightness up|down` steps the focused screen by `step` and
// shows the OSD (the brightness keys use it).
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    readonly property int step: 5

    // Screen name -> { kind: "backlight" | "ddc", percent, bus, max }.
    // Replaced as a whole on every change so bindings update.
    property var displays: ({})

    // Emitted by the keys: the OSD shows `screen`'s brightness.
    signal stepped(var screen)

    function entry(screen) { return screen ? (displays[screen.name] ?? null) : null; }
    function available(screen) { return entry(screen) !== null; }
    function percent(screen) { return entry(screen)?.percent ?? 0; }

    function update(name, fields) {
        const next = Object.assign({}, displays);
        next[name] = Object.assign({}, next[name] ?? {}, fields);
        displays = next;
    }

    function set(screen, value) {
        const e = entry(screen);
        if (!e) return;
        // Never 0% on the laptop panel: that turns it black.
        const v = Math.max(e.kind === "backlight" ? 1 : 0, Math.min(100, Math.round(value)));
        update(screen.name, { percent: v });
        if (e.kind === "backlight") {
            Quickshell.execDetached([Commands.brightnessctl, "-q", "-c", "backlight", "set", v + "%"]);
        } else {
            const pending = Object.assign({}, ddcWriter.pending);
            pending[e.bus] = Math.round(v * e.max / 100);
            ddcWriter.pending = pending;
            ddcWriter.flush();
        }
    }

    function stepBy(screen, delta) {
        const e = entry(screen);
        if (e) set(screen, e.percent + delta);
        else retryDetect();
        stepped(screen);
    }

    // Re-read current values (cheap). If a screen has no control yet (e.g.
    // DDC/CI was just enabled in the monitor's menu), detect again.
    function refresh() {
        if (!backlightQuery.running) backlightQuery.running = true;
        ddcReader.readAll();
        if (Quickshell.screens.some(s => !available(s))) retryDetect();
    }

    // `ddcutil detect` takes ~1.3 s; don't run it more than every 10 s.
    property double lastDetect: 0
    function retryDetect() {
        if (Date.now() - lastDetect < 10000) return;
        detect();
    }

    function detect() {
        lastDetect = Date.now();
        if (!backlightQuery.running) backlightQuery.running = true;
        if (!ddcDetect.running) ddcDetect.running = true;
    }

    IpcHandler {
        target: "brightness"
        function up(): void { root.stepBy(Panels.focusedScreen(), root.step); }
        function down(): void { root.stepBy(Panels.focusedScreen(), -root.step); }
    }

    // ---- Laptop panel -----------------------------------------------------
    // `-m` prints "device,class,current,percent%,max".
    Process {
        id: backlightQuery
        command: [Commands.brightnessctl, "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const panel = Quickshell.screens.find(s => s.name.startsWith("eDP"));
                const f = text.trim().split("\n")[0].split(",");
                const next = Object.assign({}, root.displays);
                for (const name of Object.keys(next))
                    if (next[name].kind === "backlight") delete next[name];
                if (panel && f.length >= 5)
                    next[panel.name] = { kind: "backlight", percent: parseInt(f[3]) };
                root.displays = next;
            }
        }
    }

    // ---- External monitors (DDC/CI) ----------------------------------------
    // `ddcutil detect --terse` lists usable monitors as "Display N" blocks
    // with "I2C bus: /dev/i2c-B" and "DRM connector: cardX-DP-1".
    Process {
        id: ddcDetect
        command: [Commands.ddcutil, "detect", "--terse"]
        stdout: StdioCollector {
            onStreamFinished: {
                const next = {};
                for (const [name, e] of Object.entries(root.displays))
                    if (e.kind === "backlight") next[name] = e;

                for (const block of text.split(/\n(?=\S)/)) {
                    if (!block.startsWith("Display ")) continue;   // skips "Invalid display"
                    const bus = (block.match(/\/dev\/i2c-(\d+)/) ?? [])[1];
                    const connector = (block.match(/DRM connector:\s*card\d+-(\S+)/) ?? [])[1];
                    if (!bus || !connector) continue;
                    const old = root.displays[connector];
                    next[connector] = { kind: "ddc", bus, max: old?.max ?? 100, percent: old?.percent ?? 0 };
                }
                root.displays = next;
                ddcReader.readAll();
            }
        }
    }

    // Reads VCP 0x10 of each DDC monitor in turn ("VCP 10 C <cur> <max>").
    Process {
        id: ddcReader

        property var queue: []
        property string name: ""

        function readAll() {
            queue = Object.entries(root.displays)
                .filter(([, e]) => e.kind === "ddc")
                .map(([name]) => name);
            if (!running) next();
        }

        function next() {
            if (queue.length === 0) return;
            name = queue[0];
            queue = queue.slice(1);
            const e = root.displays[name];
            if (!e) { next(); return; }
            command = [Commands.ddcutil, "--bus", e.bus, "getvcp", "10", "--terse"];
            running = true;
        }

        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/VCP 10 C (\d+) (\d+)/);
                if (m && root.displays[ddcReader.name]) {
                    const max = parseInt(m[2]) || 100;
                    root.update(ddcReader.name, { max, percent: Math.round(parseInt(m[1]) * 100 / max) });
                }
            }
        }
        onExited: next()
    }

    // One ddcutil write at a time; while one runs, later values for the same
    // monitor replace each other, so a dragged slider sends only the latest.
    Process {
        id: ddcWriter

        property var pending: ({})       // bus -> raw value

        function flush() {
            if (running) return;
            const buses = Object.keys(pending);
            if (buses.length === 0) return;
            const bus = buses[0];
            const rest = Object.assign({}, pending);
            const value = rest[bus];
            delete rest[bus];
            pending = rest;
            command = [Commands.ddcutil, "--bus", bus, "setvcp", "10", String(value), "--noverify"];
            running = true;
        }

        onExited: flush()
    }

    // Monitors come and go with kanshi profiles and hot-plugs.
    Connections {
        target: Quickshell
        function onScreensChanged() { redetect.restart(); }
    }
    Timer { id: redetect; interval: 2000; onTriggered: root.detect() }

    Component.onCompleted: detect()
}
