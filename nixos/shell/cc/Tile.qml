// A 2x2 toggle tile: click toggles. With `hasDetails`, a chevron on the
// right opens details (network list, Bluetooth manager); `longPressed`
// fires on press-and-hold.
import QtQuick
import qs
import qs.components

Rectangle {
    id: root

    property string title
    property string subtitle
    property bool active: false
    property bool available: true
    property bool hasDetails: false

    signal toggled()
    signal details()
    signal longPressed()

    implicitHeight: Theme.cc.tileHeight
    radius: Theme.cc.tileRadius
    color: active ? Theme.color.accent
         : area.containsMouse && available ? Theme.color.surfaceHover
         : Theme.color.surfaceElevated
    opacity: available ? 1 : 0.6

    Column {
        anchors {
            left: parent.left
            right: chevron.visible ? chevron.left : parent.right
            leftMargin: 12
            rightMargin: chevron.visible ? 0 : 12
            verticalCenter: parent.verticalCenter
        }
        spacing: 1

        Text {
            width: parent.width
            text: root.title
            elide: Text.ElideRight
            color: Theme.color.foreground
            font.family: Theme.font.family
            font.pixelSize: Theme.font.size
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            text: root.subtitle
            elide: Text.ElideRight
            color: root.active ? Theme.color.foreground : Theme.color.foregroundMuted
            opacity: root.active ? 0.85 : 1
            font.family: Theme.font.family
            font.pixelSize: Theme.font.sizeSmall
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        pressAndHoldInterval: 500
        onClicked: root.toggled()
        onPressAndHold: root.longPressed()
    }

    // Separate click target for details, above the tile's own MouseArea.
    Item {
        id: chevron
        visible: root.hasDetails
        anchors {
            right: parent.right
            top: parent.top
            bottom: parent.bottom
        }
        width: 36

        Icon {
            anchors.centerIn: parent
            path: Icons.chevronRight
            size: 16
            color: Theme.color.foreground
            opacity: chevronArea.containsMouse ? 1 : 0.7
        }

        MouseArea {
            id: chevronArea
            anchors.fill: parent
            enabled: root.available
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.details()
        }
    }
}
