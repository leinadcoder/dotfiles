// Title of the last focused window on this bar's screen, with the same
// rewrites and 24-character limit Waybar used.
//
// Uses the Wayland window list (ToplevelManager), not Hyprland.activeToplevel
// or Hyprland.focusedMonitor: in Quickshell 0.2.1 those two can point at
// deleted objects (after the last window on a workspace closes, or after
// kanshi removes a monitor), and reading them segfaults the shell. Fixed
// upstream in 0.3; ToplevelManager clears its pointer correctly in 0.2.1.
import QtQuick
import Quickshell.Wayland
import qs

Text {
    id: root

    required property var barScreen   // ShellScreen this bar is on
    required property var monitor     // its HyprlandMonitor (may be null)
    property var shown: null          // Toplevel; becomes null when it closes

    readonly property int maxLength: 24
    // Whole-title regex matches, as Waybar's `rewrite` did.
    readonly property var rewrites: [
        [/^com\.mitchellh\.ghostty$/, "Ghostty"],
        [/^.*Mozilla Firefox.*$/, "Firefox"],
        [/^.*Nemo.*$/, "Files"],
    ]

    function rewrite(title) {
        for (const [re, out] of rewrites)
            if (re.test(title))
                return out;
        return title;
    }

    function onThisScreen(toplevel) {
        const screens = toplevel.screens;
        for (let i = 0; i < screens.length; i++)
            if (screens[i] === barScreen)
                return true;
        return false;
    }

    function update() {
        const top = ToplevelManager.activeToplevel;
        if (top) {
            if (onThisScreen(top))
                shown = top;
        } else if (monitor?.focused) {
            // Focus moved to an empty workspace on this screen.
            shown = null;
        }
    }

    readonly property string full: shown ? rewrite(shown.title) : ""

    text: full.length > maxLength ? full.slice(0, maxLength - 1) + "…" : full
    visible: text !== ""
    verticalAlignment: Text.AlignVCenter
    color: Theme.color.foreground
    font.family: Theme.font.family
    font.pixelSize: Theme.font.size
    font.weight: Font.Medium

    Component.onCompleted: update()

    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() { root.update(); }
    }

    // A window's screens can resolve after it becomes active, and focus can
    // move between screens without the active window changing.
    Connections {
        target: ToplevelManager.activeToplevel
        function onScreensChanged() { root.update(); }
    }

    Connections {
        target: root.monitor
        ignoreUnknownSignals: true
        function onFocusedChanged() { root.update(); }
    }
}
