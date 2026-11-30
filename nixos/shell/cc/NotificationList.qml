// Notification history in the control centre, newest first.
import QtQuick
import qs
import qs.notifications
import qs.services

Column {
    id: root

    spacing: 8

    Item {
        width: parent.width
        height: header.implicitHeight

        SectionLabel {
            id: header
            text: "Notifications"
        }

        LinkText {
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            visible: Notifications.history.length > 0
            text: "Clear all"
            font.pixelSize: Theme.font.sizeSmall
            onClicked: Notifications.clearAll()
        }
    }

    Text {
        visible: Notifications.history.length === 0
        leftPadding: 2
        text: Notifications.dnd ? "No notifications · Do not disturb is on" : "No notifications"
        color: Theme.color.foregroundMuted
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeSmall
    }

    ListView {
        width: parent.width
        height: Math.min(contentHeight, 260)
        visible: Notifications.history.length > 0
        clip: true
        spacing: 8
        boundsBehavior: Flickable.StopAtBounds
        model: Notifications.history

        delegate: NotificationCard {
            required property var modelData
            width: ListView.view.width
            notification: modelData
            onActivated: Notifications.activate(modelData)
            onCloseRequested: modelData.dismiss()
        }
    }
}
