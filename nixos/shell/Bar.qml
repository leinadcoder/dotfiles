// Full-width top bar: no margins, corners, outline or blur. A translucent fill
// with a shadow strip that falls only downward and reserves no space.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.bar

PanelWindow {
    id: root

    required property var modelData
    screen: modelData
    readonly property var monitor: Hyprland.monitorFor(modelData)

    anchors {
        top: true
        left: true
        right: true
    }

    // The window is bar + shadow strip; only the bar reserves space and
    // takes input, so clicks fall through the shadow to the window below.
    implicitHeight: Theme.bar.height + Theme.bar.shadowSize
    exclusiveZone: Theme.bar.height
    color: "transparent"
    mask: Region { item: barArea }

    WlrLayershell.namespace: "quickshell-bar"
    WlrLayershell.layer: WlrLayer.Top

    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            top: barArea.bottom
        }
        height: Theme.bar.shadowSize
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.bar.shadow }
            GradientStop { position: 1.0; color: Theme.bar.shadowEnd }
        }
    }

    Rectangle {
        id: barArea

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        height: Theme.bar.height
        color: Theme.bar.fill

        Row {
            // Workspace cells are wider than their marks (mark + gap) so the
            // click target is generous; shift by half a gap so the first
            // mark sits exactly paddingX from the edge.
            anchors {
                left: parent.left
                leftMargin: Theme.bar.paddingX - Theme.bar.wsGap / 2
                top: parent.top
                bottom: parent.bottom
            }

            Workspaces {
                height: parent.height
            }

            WindowTitle {
                barScreen: root.modelData
                monitor: root.monitor
                height: parent.height
                leftPadding: Theme.bar.wsGap / 2 + Theme.bar.titleGap
            }
        }

        Status {
            barScreen: root.modelData
            anchors {
                right: parent.right
                rightMargin: Theme.bar.paddingX
                top: parent.top
                bottom: parent.bottom
            }
        }
    }
}
