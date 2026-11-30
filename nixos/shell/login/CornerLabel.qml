// A muted icon + text for the bottom corners of the login and lock screens:
// the keyboard layout (left) and the battery (right, lock only).
import QtQuick
import qs
import qs.components

Row {
    id: root

    property string icon
    property real iconSize: Theme.corner.keyboardIcon
    property string text

    spacing: Theme.corner.gap

    Icon {
        anchors.verticalCenter: parent.verticalCenter
        path: root.icon
        size: root.iconSize
        strokeWidth: Theme.corner.iconStroke
        color: Theme.color.foregroundMuted
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: Theme.color.foregroundMuted
        font.family: Theme.font.family
        font.pixelSize: Theme.corner.size
    }
}
