// Notification state for the bar dot and the control centre's
// do-not-disturb tile. Backed by swaync until phase 5 replaces it with the
// shell's own notification server.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property bool unread: false
    property bool dnd: false

    function toggleDnd() {
        Quickshell.execDetached([Commands.swayncClient, "-d"]);
    }

    // swaync prints one JSON line per change. "alt" is e.g. "notification",
    // "none", "dnd-notification", "dnd-none".
    Process {
        id: swaync
        running: true
        command: [Commands.swayncClient, "-swb"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const alt = JSON.parse(line).alt ?? "";
                    root.unread = alt.endsWith("notification");
                    root.dnd = alt.startsWith("dnd");
                } catch (e) {}
            }
        }
        onExited: retry.start()
    }

    Timer { id: retry; interval: 2000; onTriggered: swaync.running = true }
}
