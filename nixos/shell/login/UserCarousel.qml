// Two or more users (board D): ← [previous] [selected] [next] →. The
// selected user is the full login avatar with its ring; its neighbours are
// smaller and dim. The arrows and a click on a side avatar emit step(±1);
// the owner also maps ← / → (Prompt.switchUser) to it.
import QtQuick
import qs
import qs.components
import qs.login

Row {
    id: root

    property var users: []                     // Greeter.users
    property int index: 0                      // the selected user

    signal step(int delta)

    function at(k) {
        const n = users.length;
        return users[((index + k) % n + n) % n];
    }

    spacing: Theme.login.arrowGap

    // A brief crossfade when the selection changes.
    onIndexChanged: switchFade.restart()

    NumberAnimation {
        id: switchFade
        target: strip; property: "opacity"
        from: Theme.login.sideOpacity; to: 1
        duration: Theme.login.switchMs
        easing.type: Easing.OutCubic
    }

    // The arrows look like the power buttons (44 px glass circles).
    component Arrow: Rectangle {
        id: arrow

        property string icon
        property string label
        signal clicked()

        anchors.verticalCenter: parent.verticalCenter
        width: Theme.login.powerSize
        height: Theme.login.powerSize
        radius: Theme.login.powerRadius
        color: Theme.login.powerFill
        border.width: Theme.login.powerBorderWidth
        border.color: area.containsMouse ? Theme.color.borderStrong : Theme.login.powerBorder

        Accessible.role: Accessible.Button
        Accessible.name: label

        Icon {
            anchors.centerIn: parent
            size: Theme.login.powerIconSize
            path: arrow.icon
            color: Theme.color.foreground
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: arrow.clicked()
        }
    }

    component Side: Avatar {
        id: side

        property int offset                    // -1 or +1
        readonly property var user: root.at(offset)

        anchors.verticalCenter: parent.verticalCenter
        width: Theme.login.sideSize
        height: Theme.login.sideSize
        opacity: Theme.login.sideOpacity
        ring: false
        fill: Theme.login.sideFill
        initialSize: Theme.login.sideInitialSize
        shadowY: Theme.login.sideShadowY
        shadowBlur: Theme.login.sideShadowBlur
        shadowColor: Theme.login.sideShadow
        picture: user.avatar
        initial: user.description.charAt(0).toUpperCase()

        Accessible.role: Accessible.Button
        Accessible.name: "Switch to " + user.description

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.step(side.offset)
        }
    }

    Arrow {
        icon: Icons.chevronLeft
        label: "Previous user"
        onClicked: root.step(-1)
    }

    Item {
        width: Theme.login.stripWidth
        height: Theme.login.stripHeight

        Row {
            id: strip
            anchors.centerIn: parent
            spacing: Theme.login.carouselGap

            Side { offset: -1 }

            Avatar {
                anchors.verticalCenter: parent.verticalCenter
                picture: root.at(0).avatar
                initial: root.at(0).description.charAt(0).toUpperCase()
            }

            Side { offset: 1 }
        }
    }

    Arrow {
        icon: Icons.chevronRight
        label: "Next user"
        onClicked: root.step(1)
    }
}
