// Caps Lock state for the login and lock prompts. Qt has no Caps Lock
// modifier, so it is read from Hyprland (`hyprctl devices -j`, the main
// keyboard's capsLock): call refresh() when a prompt appears and after each
// Caps Lock key release (by then Hyprland has toggled it).
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property bool on: false

    function refresh() {
        if (query.running)
            again = true;
        else
            query.running = true;
    }

    property bool again: false

    Process {
        id: query
        command: [Commands.hyprctl, "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const kbs = JSON.parse(text).keyboards ?? [];
                    const main = kbs.find(k => k.main);
                    root.on = main ? main.capsLock === true : kbs.some(k => k.capsLock === true);
                } catch (e) {
                    // Not JSON (Hyprland not reachable): keep the last state.
                }
            }
        }
        onExited: {
            if (root.again) {
                root.again = false;
                running = true;
            }
        }
    }
}
