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

    // When kanshi moves this screen (e.g. x=0 <-> x=1920 on Super+F1/F2) or
    // changes its size or scale, Quickshell 0.2.1 keeps rendering the existing
    // surface with the old geometry: the bar's content shows shifted by the
    // distance moved, with a black block beside it. Re-create the surface once
    // the change has settled.
    property bool mapped: true
    visible: mapped

    Connections {
        target: root.modelData
        function onGeometryChanged() { remap.restart(); }
        function onLogicalPixelDensityChanged() { remap.restart(); }
    }

    Timer {
        id: remap
        interval: 300
        onTriggered: {
            root.mapped = false;
            remapShow.start();
        }
    }

    Timer {
        id: remapShow
        interval: 50
        onTriggered: root.mapped = true
    }

    // Fade in, dropping enterDrop px into place, when the bar first appears
    // (after login) and after a remap. Hyprland's own layer fade is off for
    // the bar (layerrule noanim, hyprland.nix), so this is the only one.
    property real enter: 0

    NumberAnimation {
        id: enterAnim
        target: root; property: "enter"
        from: 0; to: 1
        duration: Theme.bar.enterMs
        easing.type: Easing.OutCubic
    }

    Component.onCompleted: enterAnim.restart()
    onMappedChanged: if (mapped) enterAnim.restart()

    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            top: barArea.bottom
        }
        height: Theme.bar.shadowSize
        opacity: root.enter
        transform: Translate { y: (root.enter - 1) * Theme.bar.enterDrop }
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
        opacity: root.enter
        transform: Translate { y: (root.enter - 1) * Theme.bar.enterDrop }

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
