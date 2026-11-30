// A selectable row (output device, Wi-Fi network): text, optional detail,
// check mark when selected.
import QtQuick
import qs
import qs.components

Rectangle {
    id: root

    property string text
    property string detail
    property bool selected: false
    property bool busy: false

    signal clicked()

    implicitHeight: Theme.cc.rowHeight
    radius: Theme.cc.rowRadius
    color: selected ? Theme.cc.selected
         : area.containsMouse ? Theme.color.surfaceHover
         : "transparent"

    Text {
        anchors {
            left: parent.left
            right: detailText.left
            leftMargin: 10
            rightMargin: 8
            verticalCenter: parent.verticalCenter
        }
        text: root.text
        elide: Text.ElideRight
        color: root.selected ? Theme.color.foreground : Theme.color.foregroundMuted
        font.family: Theme.font.family
        font.pixelSize: Theme.font.size
    }

    Text {
        id: detailText
        anchors {
            right: mark.left
            rightMargin: 8
            verticalCenter: parent.verticalCenter
        }
        text: root.busy ? "Connecting…" : root.detail
        color: Theme.color.foregroundMuted
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeSmall
    }

    Icon {
        id: mark
        anchors {
            right: parent.right
            rightMargin: 10
            verticalCenter: parent.verticalCenter
        }
        size: 16
        strokeWidth: 2
        path: Icons.check
        color: Theme.color.accentActive
        opacity: root.selected ? 1 : 0
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
