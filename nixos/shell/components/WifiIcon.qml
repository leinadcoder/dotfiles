// Wi-Fi status: three arcs lit up to `level` (1-3), the rest dimmed.
// `off`: Wi-Fi switched off (crossed out). `wired`: Ethernet icon instead.
import QtQuick
import qs

Item {
    id: root

    property int level: 0               // 0 = not connected
    property bool off: false
    property bool wired: false
    property color color: Theme.color.foreground
    property color dimColor: Theme.color.inactive
    property real size: Theme.bar.iconSize

    implicitWidth: size
    implicitHeight: size

    Icon {
        anchors.fill: parent
        visible: root.wired
        size: root.size
        path: Icons.ethernet
        color: root.color
    }

    Icon {
        anchors.fill: parent
        visible: !root.wired && root.off
        size: root.size
        path: Icons.wifiOff
        color: root.dimColor
    }

    Repeater {
        model: [Icons.wifiDot, Icons.wifiSmall, Icons.wifiMedium, Icons.wifiLarge]

        Icon {
            required property string modelData
            required property int index
            anchors.fill: parent
            visible: !root.wired && !root.off
            size: root.size
            strokeWidth: index === 0 ? 2.6 : 1.8
            path: modelData
            color: root.level > 0 && root.level >= index ? root.color : root.dimColor
        }
    }
}
