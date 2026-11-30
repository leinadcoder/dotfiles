// Quickshell entry point. Deployed to ~/.config/quickshell by quickshell.nix,
// which also generates Theme.qml and Commands.qml next to this file.
import QtQuick
import Quickshell

ShellRoot {
    // One bar per screen; Quickshell adds and removes bars as outputs come
    // and go (kanshi profile switches, hot-plug).
    Variants {
        model: Quickshell.screens

        Bar {}
    }

    // Volume OSD; moves to the focused screen each time it shows.
    Osd {}
}
