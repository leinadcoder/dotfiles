// SVG path data for the shell's stroke icons (24-unit grid).
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property string speaker: "M4 9h3l5-4v14l-5-4H4z M16 9a4 4 0 0 1 0 6"
    readonly property string speakerMuted: "M4 9h3l5-4v14l-5-4H4z M16 9l5 6M21 9l-5 6"
    readonly property string sun: "M12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8z M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4"
    readonly property string chevronRight: "M9 6l6 6-6 6"
    readonly property string chevronLeft: "M15 6l-6 6 6 6"
    readonly property string check: "M5 12l5 5 9-10"
    readonly property string close: "M6 6l12 12M18 6L6 18"
    readonly property string padlock: "M7 11h10a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-5a2 2 0 0 1 2-2z M8 11V8a4 4 0 0 1 8 0v3"
    readonly property string moon: "M20 14.5A8 8 0 1 1 9.5 4a6.5 6.5 0 0 0 10.5 10.5z"
    readonly property string logout: "M10 4H6a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h4 M15 8l4 4-4 4M19 12H9"
    readonly property string restart: "M20 12a8 8 0 1 1-2.3-5.6 M20 4v5h-5"
    readonly property string power: "M12 3v9 M6.3 6.3a8 8 0 1 0 11.4 0"
}
