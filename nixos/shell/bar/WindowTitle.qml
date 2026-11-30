// Title of the last focused window on this bar's monitor, with the same
// rewrites and 24-character limit Waybar used.
import QtQuick
import Quickshell.Hyprland
import qs

Text {
    id: root

    required property var monitor
    property var shown: null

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

    function update() {
        const top = Hyprland.activeToplevel;
        if (top && top.monitor === monitor)
            shown = top;
        else if (!top && Hyprland.focusedMonitor === monitor)
            shown = null;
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
        target: Hyprland
        function onActiveToplevelChanged() { root.update(); }
        function onFocusedMonitorChanged() { root.update(); }
    }

    // A toplevel's monitor can resolve after it becomes active.
    Connections {
        target: Hyprland.activeToplevel
        function onMonitorChanged() { root.update(); }
    }
}
