// A muted icon + text for the bottom corners of the login and lock screens:
// the keyboard layout (left) and the battery (right, lock only). With
// `level` set (0–1), the icon is the battery outline filled to that level.
import QtQuick
import qs
import qs.components

Row {
    id: root

    property string icon
    property real iconSize: Theme.corner.keyboardIcon
    property string text
    property real level: -1

    spacing: Theme.corner.gap

    Icon {
        id: glyph
        anchors.verticalCenter: parent.verticalCenter
        path: root.icon
        size: root.iconSize
        strokeWidth: Theme.corner.iconStroke
        color: Theme.color.foregroundMuted

        // Charge inside Icons.battery's body (x 4–16, y 9–15 on its 24 grid).
        Rectangle {
            readonly property real unit: root.iconSize / 24
            visible: root.level >= 0
            x: 4 * unit
            y: 9 * unit
            width: 12 * unit * Math.max(0, Math.min(1, root.level))
            height: 6 * unit
            radius: unit
            color: Theme.color.foregroundMuted
        }
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: Theme.color.foregroundMuted
        font.family: Theme.font.family
        font.pixelSize: Theme.corner.size
    }
}
