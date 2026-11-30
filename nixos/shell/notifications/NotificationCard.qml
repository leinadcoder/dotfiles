// One notification: app icon or image, app name, summary, body, actions,
// and a close button that dismisses it for good. Used by the popups and the
// control centre's history.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs
import qs.components
import qs.services

Rectangle {
    id: root

    required property var notification
    property bool popup: false
    readonly property bool critical: notification?.urgency === NotificationUrgency.Critical
    readonly property string iconSource: !notification ? ""
        : notification.image !== "" ? notification.image
        : notification.appIcon === "" ? ""
        : notification.appIcon.startsWith("/") ? "file://" + notification.appIcon
        : Quickshell.iconPath(notification.appIcon, true)
    readonly property var buttons: !notification ? []
        : notification.actions.filter(a => a.identifier !== "default")
    readonly property alias hovered: area.containsMouse

    signal activated()
    signal closeRequested()

    implicitHeight: body.implicitHeight + 2 * pad
    readonly property int pad: popup ? Theme.notification.padding : 12

    radius: popup ? Theme.popover.radiusNotification : Theme.cc.cardRadius
    color: popup ? Theme.popover.fill : Theme.cc.cardFill
    border.width: critical ? Theme.notification.urgentBorder : 0
    border.color: Theme.color.urgent

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }

    Row {
        id: body
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: root.pad
        }
        spacing: 12

        Image {
            id: icon
            visible: root.popup && root.iconSource !== "" && status !== Image.Error
            width: visible ? Theme.notification.iconSize : 0
            height: width
            source: root.popup ? root.iconSource : ""
            sourceSize.width: Theme.notification.iconSize * 2
            sourceSize.height: Theme.notification.iconSize * 2
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }

        Column {
            width: parent.width - (icon.visible ? icon.width + parent.spacing : 0)
            spacing: 2

            Item {
                width: parent.width
                height: Math.max(appLabel.implicitHeight, 16)
                visible: root.popup

                Text {
                    id: appLabel
                    anchors {
                        left: parent.left
                        right: closeButton.left
                        verticalCenter: parent.verticalCenter
                    }
                    text: root.notification?.appName ?? ""
                    elide: Text.ElideRight
                    color: root.critical ? Theme.color.urgent : Theme.color.foregroundMuted
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeSmall - 1
                }

                CloseButton {
                    id: closeButton
                    anchors {
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                    }
                    onClicked: root.closeRequested()
                }
            }

            Item {
                width: parent.width
                height: summary.implicitHeight

                Text {
                    id: summary
                    anchors {
                        left: parent.left
                        right: root.popup ? parent.right : historyClose.left
                    }
                    text: root.notification?.summary ?? ""
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: Theme.color.foreground
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.size
                    font.weight: Font.DemiBold
                }

                CloseButton {
                    id: historyClose
                    visible: !root.popup
                    anchors {
                        right: parent.right
                        top: parent.top
                    }
                    onClicked: root.closeRequested()
                }
            }

            Text {
                width: parent.width
                visible: text !== ""
                text: root.notification?.body ?? ""
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: root.popup ? 4 : 2
                elide: Text.ElideRight
                color: Theme.color.foregroundMuted
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeSmall
            }

            Flow {
                width: parent.width
                visible: root.popup && root.buttons.length > 0
                topPadding: 6
                spacing: 6

                Repeater {
                    model: root.buttons

                    Rectangle {
                        required property var modelData
                        width: actionText.implicitWidth + 20
                        height: 28
                        radius: Theme.cc.rowRadius
                        color: actionArea.containsMouse ? Theme.color.surfaceHover : Theme.color.surfaceElevated

                        Text {
                            id: actionText
                            anchors.centerIn: parent
                            text: parent.modelData.text
                            color: Theme.color.foreground
                            font.family: Theme.font.family
                            font.pixelSize: Theme.font.sizeSmall
                        }

                        MouseArea {
                            id: actionArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                parent.modelData.invoke();
                                Notifications.hidePopup(root.notification);
                            }
                        }
                    }
                }
            }
        }
    }

    component CloseButton: Item {
        signal clicked()

        width: 20
        height: 20

        Icon {
            anchors.centerIn: parent
            size: 14
            strokeWidth: 2
            path: Icons.close
            color: closeArea.containsMouse ? Theme.color.foreground : Theme.color.foregroundMuted
        }

        MouseArea {
            id: closeArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }
    }
}
