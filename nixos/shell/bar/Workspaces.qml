// Workspaces 1-4, always shown. The focused one is a dot in accentActive
// (one visible on another monitor is a dot in accent); the rest are squares,
// faded when empty. Click to switch.
import QtQuick
import Quickshell.Hyprland
import qs

Row {
    id: root

    Repeater {
        model: 4

        Item {
            id: cell

            required property int index
            readonly property int wsId: index + 1
            readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId) ?? null

            readonly property bool focused: ws?.focused ?? false
            readonly property bool shownElsewhere: (ws?.active ?? false) && !focused
            readonly property bool urgent: ws?.urgent ?? false
            readonly property bool empty: !ws || ws.toplevels.values.length === 0
            readonly property bool dot: focused || shownElsewhere

            width: Theme.bar.wsSize + Theme.bar.wsGap
            height: root.height

            Rectangle {
                anchors.centerIn: parent
                width: cell.dot ? Theme.bar.wsActiveSize : Theme.bar.wsSize
                height: width
                radius: cell.dot ? width / 2 : 0
                color: cell.focused ? Theme.color.accentActive
                     : cell.shownElsewhere ? Theme.color.accent
                     : cell.urgent ? Theme.color.urgent
                     : Theme.color.inactive
                opacity: !cell.dot && !cell.urgent && cell.empty ? Theme.bar.wsEmptyOpacity : 1
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch("workspace " + cell.wsId)
            }
        }
    }
}
