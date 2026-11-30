// Quickshell entry point. Deployed to ~/.config/quickshell by quickshell.nix,
// which also generates Theme.qml and Commands.qml next to this file.
import QtQuick
import Quickshell
import qs.notifications

ShellRoot {
    // One bar per screen; Quickshell adds and removes bars as outputs come
    // and go (kanshi profile switches, hot-plug).
    Variants {
        id: bars
        model: Quickshell.screens

        Bar {}
    }

    // Opens from the bar (clock, volume, battery) or `qs ipc call
    // controlCentre toggle|power`. Clicks on any bar don't close it.
    ControlCentre {
        barWindows: bars.instances
    }

    // Volume OSD; moves to the focused screen each time it shows.
    Osd {}

    // Notification popups (the server itself is services/Notifications.qml).
    Popups {}
}
