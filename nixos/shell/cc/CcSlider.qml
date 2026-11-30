// Label (icon + text), a 6 px track and the value. Dragging or clicking the
// track emits `moved` at most every 50 ms plus once on release, so
// command-backed values (winvol, brightnessctl) aren't spawned per pixel.
import QtQuick
import qs
import qs.components

Item {
    id: root

    property string label
    property string iconPath
    property real value: 0               // 0-100, from the service
    property bool dimmed: false          // muted: grey fill, value text below
    property string valueText: Math.round(shownValue) + "%"
    property bool iconClickable: false

    readonly property real shownValue: drag.pressed ? drag.value : value

    signal moved(int value)
    signal iconClicked()

    implicitHeight: 24

    Item {
        id: labelArea
        width: Theme.cc.labelWidth
        height: parent.height

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                path: root.iconPath
                size: 16
                color: root.dimmed ? Theme.color.foregroundMuted : Theme.color.foreground
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.label
                color: Theme.color.foregroundMuted
                font.family: Theme.font.family
                font.pixelSize: Theme.font.size
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.iconClickable
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
        }
    }

    Rectangle {
        id: track
        anchors {
            left: labelArea.right
            right: valueLabel.left
            rightMargin: 12
            verticalCenter: parent.verticalCenter
        }
        height: Theme.cc.track
        radius: height / 2
        color: Theme.color.border

        Rectangle {
            width: track.width * Math.max(0, Math.min(100, root.shownValue)) / 100
            height: parent.height
            radius: parent.radius
            color: root.dimmed ? Theme.color.inactive : Theme.color.accentActive
        }

        MouseArea {
            id: drag

            property real value: 0
            property real sent: -1

            function update(x) {
                value = Math.max(0, Math.min(100, Math.round(x / track.width * 100)));
                if (!throttle.running) { send(); throttle.start(); }
            }
            function send() {
                if (value !== sent) { sent = value; root.moved(value); }
            }

            anchors {
                fill: parent
                topMargin: -9
                bottomMargin: -9
            }
            cursorShape: Qt.PointingHandCursor
            onPressed: mouse => { sent = -1; update(mouse.x); }
            onPositionChanged: mouse => update(mouse.x)
            onReleased: send()

            Timer { id: throttle; interval: 50; onTriggered: drag.send() }
        }
    }

    Text {
        id: valueLabel
        anchors {
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        width: Theme.cc.valueWidth
        horizontalAlignment: Text.AlignRight
        text: root.valueText
        color: root.dimmed ? Theme.color.foregroundMuted : Theme.color.foreground
        font.family: Theme.font.family
        font.pixelSize: Theme.font.size
        font.features: { "tnum": 1 }
    }
}
