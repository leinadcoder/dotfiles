// Restart and shut down: the login screen's bottom-right corner (board A).
// Same pattern as the control centre's PowerRow: the first click arms a
// button (urgentSoft fill, urgent edge and icon) and shows "Click … again to
// confirm" above them; it disarms after disarmMs; the second click emits
// action(). Tab reaches them, Enter or Space activates, Esc emits escaped()
// so the owner can hand focus back to the prompt.
import QtQuick
import qs
import qs.components

Column {
    id: root

    property string armed: ""            // "restart" | "shutdown" awaiting confirmation

    signal action(string name)
    signal escaped()

    readonly property var items: [
        { name: "restart", label: "Restart", icon: Icons.restart, urgent: false },
        { name: "shutdown", label: "Shut down", icon: Icons.power, urgent: true },
    ]

    function activate(item) {
        if (armed !== item.name) {
            armed = item.name;
            disarm.restart();
            return;
        }
        armed = "";
        disarm.stop();
        action(item.name);
    }

    spacing: Theme.login.noteGap

    Text {
        anchors.right: parent.right
        height: Theme.login.noteHeight
        verticalAlignment: Text.AlignVCenter
        text: root.armed === "restart" ? "Click Restart again to confirm"
            : root.armed === "shutdown" ? "Click Shut down again to confirm"
            : ""
        color: Theme.color.urgent
        font.family: Theme.font.family
        font.pixelSize: Theme.login.noteSize
    }

    Row {
        anchors.right: parent.right
        spacing: Theme.login.powerGap

        Repeater {
            model: root.items

            Rectangle {
                id: button

                required property var modelData
                readonly property bool isArmed: root.armed === modelData.name

                width: Theme.login.powerSize
                height: Theme.login.powerSize
                radius: Theme.login.powerRadius
                color: isArmed ? Theme.color.urgentSoft : Theme.login.powerFill
                border.width: Theme.login.powerBorderWidth
                border.color: isArmed ? Theme.color.urgent
                    : activeFocus ? Theme.color.accentActive
                    : area.containsMouse ? Theme.color.borderStrong
                    : Theme.login.powerBorder

                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: modelData.label
                Keys.onReturnPressed: root.activate(modelData)
                Keys.onEnterPressed: root.activate(modelData)
                Keys.onSpacePressed: root.activate(modelData)
                Keys.onEscapePressed: root.escaped()

                Icon {
                    anchors.centerIn: parent
                    size: Theme.login.powerIconSize
                    path: button.modelData.icon
                    color: button.isArmed || button.modelData.urgent ? Theme.color.urgent : Theme.color.foreground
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

    Timer {
        id: disarm
        interval: Theme.login.disarmMs
        onTriggered: root.armed = ""
    }
}
