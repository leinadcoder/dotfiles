// Volume OSD: a pill at the bottom centre of the focused screen. Shows on any
// volume or mute change of the default sink (keys, bar scroll, other apps),
// hides 1.2 s after the last change with a 150 ms fade. Never takes input.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services

PanelWindow {
    id: root

    // Room around the pill for its shadow (blur + offset).
    readonly property int pad: 44

    anchors.bottom: true           // bottom only: the compositor centres it
    margins.bottom: Theme.osd.bottom - pad
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: Theme.osd.width + 2 * pad
    implicitHeight: Theme.osd.height + 2 * pad
    color: "transparent"
    mask: Region {}                // empty: clicks pass through
    visible: false

    WlrLayershell.namespace: "quickshell-popover"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // The bar's monitor objects are safe to read; Hyprland.focusedMonitor
    // can dangle in Quickshell 0.2.1 (see bar/WindowTitle.qml).
    function focusedScreen() {
        for (const s of Quickshell.screens) {
            const m = Hyprland.monitorFor(s);
            if (m && m.focused)
                return s;
        }
        return Quickshell.screens[0];
    }

    function flash() {
        if (Panels.controlCentreOpen)
            return;
        const s = focusedScreen();
        if (screen !== s)
            screen = s;
        fade.stop();
        content.opacity = 1;
        visible = true;
        hideTimer.restart();
    }

    Connections {
        target: Volume
        function onAdjusted() { root.flash(); }
    }

    Connections {
        target: Panels
        function onControlCentreOpenChanged() {
            if (Panels.controlCentreOpen) {
                hideTimer.stop();
                fade.stop();
                root.visible = false;
            }
        }
    }

    Timer {
        id: hideTimer
        interval: 1200
        onTriggered: fade.start()
    }

    NumberAnimation {
        id: fade
        target: content
        property: "opacity"
        to: 0
        duration: 150
        onFinished: root.visible = false
    }

    Item {
        id: content
        anchors.fill: parent

        Repeater {
            model: Theme.osd.shadow
            RectangularShadow {
                required property var modelData
                anchors.fill: pill
                radius: pill.radius
                offset.y: modelData.y
                blur: modelData.blur
                color: modelData.color
            }
        }

        Rectangle {
            id: pill
            anchors.centerIn: parent
            width: Theme.osd.width
            height: Theme.osd.height
            radius: Theme.popover.radiusOsd
            color: Theme.popover.fill

            Row {
                anchors {
                    fill: parent
                    leftMargin: Theme.osd.paddingX
                    rightMargin: Theme.osd.paddingX
                }
                spacing: Theme.osd.gap

                // Speaker, with sound waves or a cross when muted
                // (24-unit stroke icons from the mockup, drawn at 18 px).
                Item {
                    width: Theme.osd.iconSize
                    height: parent.height

                    Shape {
                        anchors.centerIn: parent
                        width: 24
                        height: 24
                        scale: Theme.osd.iconSize / 24
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeColor: Theme.color.foreground
                            strokeWidth: 1.8
                            fillColor: "transparent"
                            joinStyle: ShapePath.RoundJoin
                            capStyle: ShapePath.RoundCap
                            PathSvg { path: "M4 9h3l5-4v14l-5-4H4z" }
                        }
                        ShapePath {
                            strokeColor: Theme.color.foreground
                            strokeWidth: 1.8
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap
                            PathSvg { path: Volume.muted ? "M16 9l5 6M21 9l-5 6" : "M16 9a4 4 0 0 1 0 6" }
                        }
                    }
                }

                Rectangle {
                    id: track
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - Theme.osd.iconSize - label.width - 2 * parent.spacing
                    height: Theme.osd.trackHeight
                    radius: height / 2
                    color: Theme.color.border

                    Rectangle {
                        width: Volume.muted ? 0 : track.width * Math.min(Volume.percent, 100) / 100
                        height: parent.height
                        radius: parent.radius
                        color: Theme.color.accentActive
                    }
                }

                Text {
                    id: label
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(Theme.osd.labelWidth, implicitWidth)
                    horizontalAlignment: Text.AlignRight
                    text: Volume.muted ? "Muted" : Volume.percent + "%"
                    color: Volume.muted ? Theme.color.foregroundMuted : Theme.color.foreground
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.size
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
}
