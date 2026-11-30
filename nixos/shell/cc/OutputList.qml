// Output devices: every PipeWire sink. Clicking one makes it the default.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs
import qs.services

Column {
    id: root

    signal settingsRequested()

    readonly property var sinks: Pipewire.nodes.values
        .filter(n => n.isSink && !n.isStream && n.audio)

    spacing: 2

    SectionLabel {
        text: "Output"
        bottomPadding: 4
    }

    Repeater {
        model: root.sinks

        ListRow {
            required property var modelData
            width: root.width
            text: modelData.description || modelData.nickname || modelData.name
            selected: modelData === Volume.sink
            onClicked: Pipewire.preferredDefaultAudioSink = modelData
        }
    }

    LinkText {
        topPadding: 4
        text: "Sound settings…"
        onClicked: root.settingsRequested()
    }
}
