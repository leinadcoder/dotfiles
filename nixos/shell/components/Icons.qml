// SVG path data for the shell's stroke icons (24-unit grid).
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property string speaker: "M4 9h3l5-4v14l-5-4H4z M16 9a4 4 0 0 1 0 6"
    readonly property string speakerHigh: "M4 9h3l5-4v14l-5-4H4z M16 9a4 4 0 0 1 0 6 M19 6a8.5 8.5 0 0 1 0 12"
    readonly property string speakerOff: "M4 9h3l5-4v14l-5-4H4z"
    readonly property string headphones: "M3 18v-6a9 9 0 0 1 18 0v6 M21 19a2 2 0 0 1-2 2h-1a2 2 0 0 1-2-2v-3a2 2 0 0 1 2-2h3z M3 19a2 2 0 0 0 2 2h1a2 2 0 0 0 2-2v-3a2 2 0 0 0-2-2H3z"
    readonly property string bluetooth: "M6.5 6.5l11 11L12 23V1l5.5 5.5-11 11"
    readonly property string bluetoothOff: "M6.5 6.5l11 11L12 23V1l5.5 5.5-11 11 M3 3l18 18"
    readonly property string wifiSmall: "M8.53 16.11a6 6 0 0 1 6.95 0"
    readonly property string wifiMedium: "M5 12.55a11 11 0 0 1 14.08 0"
    readonly property string wifiLarge: "M1.42 9a16 16 0 0 1 21.16 0"
    readonly property string wifiDot: "M12 20h.01"
    readonly property string wifiOff: "M2 2l20 20 M8.53 16.11a6 6 0 0 1 6.95 0 M5 12.55a10.9 10.9 0 0 1 5.17-2.39 M16.72 11.06a10.9 10.9 0 0 1 2.36 1.49 M1.42 9a15.9 15.9 0 0 1 4.7-2.88 M10.71 5.05A16 16 0 0 1 22.58 9 M12 20h.01"
    readonly property string ethernet: "M9 2h6v6H9z M3 16h6v6H3z M15 16h6v6h-6z M6 16v-4h12v4 M12 12V8"
    readonly property string bell: "M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9 M13.73 21a2 2 0 0 1-3.46 0"
    readonly property string bellOff: "M13.73 21a2 2 0 0 1-3.46 0 M18.63 13A17.9 17.9 0 0 1 18 8 M6.26 6.26A5.9 5.9 0 0 0 6 8c0 7-3 9-3 9h14 M18 8a6 6 0 0 0-9.33-5 M2 2l20 20"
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
    readonly property string battery: "M4 7h14a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V9a2 2 0 0 1 2-2z M22 11v2"
    readonly property string keyboard: "M4 6h16a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2z M6 10h.01M10 10h.01M14 10h.01M18 10h.01M7 14h10"
}
