// Horizontal battery: an outline with a nub on the right, filled to
// `percent`. Green while charging, amber <= 30%, red <= 15%.
import QtQuick
import qs

Item {
    id: root

    property int percent: 0
    property bool charging: false
    readonly property color level: charging ? Theme.color.success
        : percent <= 15 ? Theme.color.urgent
        : percent <= 30 ? Theme.color.warning
        : Theme.color.foreground

    implicitWidth: Theme.bar.batteryWidth + 3
    implicitHeight: Theme.bar.batteryHeight

    Rectangle {
        id: body
        width: Theme.bar.batteryWidth
        height: Theme.bar.batteryHeight
        radius: Theme.bar.batteryRadius
        color: "transparent"
        border.width: Theme.bar.batteryBorder
        border.color: Theme.color.foreground

        Rectangle {
            readonly property real inset: Theme.bar.batteryBorder + 1
            x: inset
            y: inset
            height: parent.height - 2 * inset
            width: Math.max(0, (parent.width - 2 * inset) * Math.min(root.percent, 100) / 100)
            radius: Math.max(0, Theme.bar.batteryRadius - inset)
            color: root.level
        }
    }

    // Terminal nub.
    Rectangle {
        anchors {
            left: body.right
            leftMargin: 1
            verticalCenter: body.verticalCenter
        }
        width: 2
        height: body.height * 0.45
        radius: 1
        color: Theme.color.foreground
    }
}
