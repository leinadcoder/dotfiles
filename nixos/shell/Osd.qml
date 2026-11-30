// OSD: a pill at the bottom centre of the focused screen. Shows volume on any
// volume or mute change of the default sink (keys, bar scroll, other apps)
// and brightness when the brightness keys step a screen. Hides 1.2 s after the
// last change with a 150 ms fade. Never takes input.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.components
import qs.services

PanelWindow {
    id: root

    // Room around the pill for its shadow (blur + offset).
    readonly property int pad: 44

    property string mode: "volume"      // "volume" | "brightness"
    readonly property bool isVolume: mode === "volume"
    readonly property bool brightnessKnown: Brightness.available(screen)

    readonly property string icon: isVolume ? (Volume.muted ? Icons.speakerMuted : Icons.speaker) : Icons.sun
    readonly property real fill: isVolume ? (Volume.muted ? 0 : Volume.percent) : Brightness.percent(screen)
    readonly property bool dimmed: isVolume ? Volume.muted : !brightnessKnown
    readonly property string label: isVolume ? (Volume.muted ? "Muted" : Volume.percent + "%")
        : brightnessKnown ? Brightness.percent(screen) + "%"
        : "No control"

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

    function flash(what, onScreen) {
        if (Panels.controlCentreOpen)
            return;
        mode = what ?? "volume";
        const s = onScreen ?? Panels.focusedScreen();
        if (screen !== s)
            screen = s;
        fade.stop();
        content.opacity = 1;
        visible = true;
        hideTimer.restart();
    }

    Connections {
        target: Volume
        function onAdjusted() { root.flash("volume"); }
    }

    Connections {
        target: Brightness
        function onStepped(screen) { root.flash("brightness", screen); }
    }

    // `qs ipc call osd show|hold|hide`: show the OSD without changing the
    // volume; `hold` keeps it up until `hide` (the screenshot test uses it).
    IpcHandler {
        target: "osd"
        function show(): void { root.flash("volume"); }
        function hold(): void { root.flash("volume"); hideTimer.stop(); }
        function hide(): void { hideTimer.stop(); fade.start(); }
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

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    size: Theme.osd.iconSize
                    path: root.icon
                    color: Theme.color.foreground
                }

                Rectangle {
                    id: track
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - Theme.osd.iconSize - label.width - 2 * parent.spacing
                    height: Theme.osd.trackHeight
                    radius: height / 2
                    color: Theme.color.border

                    Rectangle {
                        width: track.width * Math.max(0, Math.min(root.fill, 100)) / 100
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
                    text: root.label
                    color: root.dimmed ? Theme.color.foregroundMuted : Theme.color.foreground
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.size
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
}
