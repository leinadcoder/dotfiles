// Notification popups: up to 3 cards stacked top right under the bar, on the
// screen that had focus when the first one arrived. Each hides after the
// app's timeout (5 s if it sets none); critical ones stay until dismissed.
// Hovering pauses the timer. Hidden while the control centre is open.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

PanelWindow {
    id: root

    readonly property int shadowPad: 64
    readonly property bool hasPopups: Notifications.popups.length > 0

    visible: hasPopups && !Panels.controlCentreOpen
    onHasPopupsChanged: if (hasPopups) screen = Panels.focusedScreen()

    // Full screen height, so new cards never need the surface to resize
    // (see ControlCentre.qml); only the cards take input.
    anchors {
        top: true
        right: true
        bottom: true
    }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: shadowPad + Theme.notification.width + Theme.cc.right
    color: "transparent"
    mask: Region { item: stack }

    WlrLayershell.namespace: "quickshell-popover"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Column {
        id: stack
        x: parent.width - width - Theme.cc.right
        y: Theme.bar.height + Theme.cc.top
        width: Theme.notification.width
        spacing: Theme.notification.gap

        Repeater {
            model: Notifications.popups

            Item {
                id: slot

                required property var modelData
                readonly property var n: modelData

                width: stack.width
                height: card.implicitHeight

                Repeater {
                    model: Theme.popover.shadow
                    RectangularShadow {
                        required property var modelData
                        anchors.fill: card
                        radius: card.radius
                        offset.y: modelData.y
                        blur: modelData.blur
                        color: modelData.color
                    }
                }

                NotificationCard {
                    id: card
                    width: parent.width
                    notification: slot.n
                    popup: true
                    onActivated: Notifications.activate(slot.n)
                    onCloseRequested: slot.n.dismiss()
                }

                Timer {
                    interval: slot.n && slot.n.expireTimeout > 0 ? slot.n.expireTimeout : Notifications.defaultTimeout
                    running: !!slot.n && !card.critical && !card.hovered
                    onTriggered: Notifications.hidePopup(slot.n)
                }

                // Closed by the app or dismissed: drop the popup.
                Connections {
                    target: slot.n
                    function onClosed() { Notifications.hidePopup(slot.n); }
                }
            }
        }
    }
}
