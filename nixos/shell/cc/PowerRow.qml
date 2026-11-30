// Lock, suspend, log out, restart, shut down. Restart and shut down need a
// second click within 3 s. Keyboard: Left/Right move, Enter/Space activate
// (Super+Shift+Q opens the control centre with focus here).
import QtQuick
import Quickshell
import qs
import qs.components

Column {
    id: root

    property string armed: ""            // "restart" | "shutdown" awaiting confirmation

    signal action(string name)

    function focusFirst() { buttons.itemAt(0).forceActiveFocus(); }

    readonly property var items: [
        { name: "lock", label: "Lock", icon: Icons.padlock },
        { name: "suspend", label: "Suspend", icon: Icons.moon },
        { name: "logout", label: "Log out", icon: Icons.logout },
        { name: "restart", label: "Restart", icon: Icons.restart, confirm: true },
        { name: "shutdown", label: "Shut down", icon: Icons.power, confirm: true, urgent: true },
    ]

    function activate(item) {
        if (item.confirm && armed !== item.name) {
            armed = item.name;
            disarm.restart();
            return;
        }
        armed = "";
        action(item.name);
    }

    spacing: 8

    Row {
        width: parent.width
        spacing: (width - root.items.length * Theme.cc.powerWidth) / (root.items.length - 1)

        Repeater {
            id: buttons
            model: root.items

            Rectangle {
                id: button

                required property var modelData
                required property int index
                readonly property bool isArmed: root.armed === modelData.name
                readonly property bool urgentLook: isArmed || modelData.urgent === true

                width: Theme.cc.powerWidth
                height: Theme.cc.powerHeight
                radius: Theme.cc.powerRadius
                color: urgentLook ? Theme.color.urgentSoft
                     : area.containsMouse || activeFocus ? Theme.color.surfaceHover
                     : Theme.color.surfaceElevated
                border.width: activeFocus || isArmed ? 1 : 0
                border.color: urgentLook ? Theme.color.urgent : Theme.color.accentActive

                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: modelData.label
                Keys.onReturnPressed: root.activate(modelData)
                Keys.onEnterPressed: root.activate(modelData)
                Keys.onSpacePressed: root.activate(modelData)
                Keys.onLeftPressed: if (index > 0) buttons.itemAt(index - 1).forceActiveFocus()
                Keys.onRightPressed: if (index < root.items.length - 1) buttons.itemAt(index + 1).forceActiveFocus()

                Icon {
                    anchors.centerIn: parent
                    path: button.modelData.icon
                    color: button.urgentLook ? Theme.color.urgent : Theme.color.foreground
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activate(button.modelData)
                }
            }
        }
    }

    // Name of the hovered/focused action, or the confirmation prompt.
    Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.armed === "restart" ? "Click Restart again to confirm"
            : root.armed === "shutdown" ? "Click Shut down again to confirm"
            : ""
        visible: text !== ""
        color: Theme.color.urgent
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeSmall
    }

    Timer { id: disarm; interval: 3000; onTriggered: root.armed = "" }
}
