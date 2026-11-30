// Control centre: opens under the bar at the top right of a screen, from the
// clock/volume/battery or `qs ipc call controlCentre toggle|power`.
// Closes on Esc, a click outside (HyprlandFocusGrab) or a second toggle.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import qs
import qs.cc
import qs.components
import qs.services

PanelWindow {
    id: root

    property var barWindows: []          // clicks on the bars don't count as "outside"
    property bool shown: false
    property string page: "main"         // "main" | "wifi"

    // Room for the popover shadow to the left of and below the panel.
    readonly property int shadowPad: 64

    function openOn(screen, from) {
        if (shown && root.screen !== screen) shown = false;
        if (root.screen !== screen) root.screen = screen;
        Panels.openedFrom = from;
        Panels.controlCentreScreen = screen;
        page = "main";
        powerRow.armed = "";
        Network.refresh();
        NightLight.refresh();
        Brightness.refresh();
        shown = true;
        content.forceActiveFocus();
    }

    function close() {
        shown = false;
        page = "main";
    }

    function toggle(screen, from) {
        if (shown && root.screen === screen) close();
        else openOn(screen, from);
    }

    function run(name) {
        close();
        const cmd = {
            lock: [Commands.hyprlock],
            suspend: [Commands.systemctl, "suspend"],
            logout: [Commands.hyprctl, "dispatch", "exit"],
            restart: [Commands.systemctl, "reboot"],
            shutdown: [Commands.systemctl, "poweroff"],
        }[name];
        if (cmd) Quickshell.execDetached(cmd);
    }

    visible: shown
    onShownChanged: Panels.controlCentreOpen = shown

    anchors {
        top: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: shadowPad + Theme.cc.width + Theme.cc.right
    implicitHeight: Theme.bar.height + Theme.cc.top + panel.height + shadowPad
    color: "transparent"
    mask: Region { item: panel }

    WlrLayershell.namespace: "quickshell-popover"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    HyprlandFocusGrab {
        windows: [root].concat(root.barWindows)
        active: root.shown
        onCleared: root.close()
    }

    IpcHandler {
        target: "controlCentre"

        function toggle(): void { root.toggle(Panels.focusedScreen(), "ipc"); }
        function open(): void { root.openOn(Panels.focusedScreen(), "ipc"); }
        function close(): void { root.close(); }
        // Super+Shift+Q: open with keyboard focus on the power row.
        function power(): void {
            root.openOn(Panels.focusedScreen(), "ipc");
            powerRow.focusFirst();
        }
    }

    Connections {
        target: Panels
        function onControlCentreRequested(screen, from) { root.toggle(screen, from); }
    }

    FocusScope {
        id: content
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.page === "wifi" ? root.page = "main" : root.close()

        Repeater {
            model: Theme.popover.shadow
            RectangularShadow {
                required property var modelData
                anchors.fill: panel
                radius: panel.radius
                offset.y: modelData.y
                blur: modelData.blur
                color: modelData.color
            }
        }

        Rectangle {
            id: panel
            x: parent.width - width - Theme.cc.right
            y: Theme.bar.height + Theme.cc.top
            width: Theme.cc.width
            height: (root.page === "main" ? main.implicitHeight : wifiLoader.implicitHeight) + 2 * Theme.cc.padding
            radius: Theme.popover.radiusControlCentre
            color: Theme.popover.fill

            Column {
                id: main
                visible: root.page === "main"
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: Theme.cc.padding
                }
                spacing: Theme.cc.gap

                // 1. Toggles
                Grid {
                    width: parent.width
                    columns: 2
                    spacing: Theme.cc.tileGap

                    readonly property real tileWidth: (width - spacing) / 2
                    readonly property var bt: Bluetooth.defaultAdapter
                    readonly property var btConnected: bt ? bt.devices.values.filter(d => d.connected) : []

                    Tile {
                        width: parent.tileWidth
                        title: "Wi-Fi"
                        available: Network.hasWifi
                        active: Network.wifiEnabled
                        subtitle: !Network.hasWifi ? "No adapter"
                            : !Network.wifiEnabled ? "Off"
                            : Network.ssid !== "" ? Network.ssid
                            : Network.wired ? "On · Ethernet"
                            : "Not connected"
                        hasDetails: true
                        onToggled: Network.setWifi(!Network.wifiEnabled)
                        onDetails: root.page = "wifi"
                    }

                    Tile {
                        width: parent.tileWidth
                        title: "Bluetooth"
                        available: !!parent.bt
                        active: !!parent.bt && parent.bt.enabled
                        subtitle: !parent.bt ? "Unavailable"
                            : !parent.bt.enabled ? "Off"
                            : parent.btConnected.length > 0 ? parent.btConnected[0].name
                            : "On"
                        hasDetails: true
                        onToggled: parent.bt.enabled = !parent.bt.enabled
                        onDetails: { root.close(); Quickshell.execDetached([Commands.bluemanManager]); }
                        onLongPressed: { root.close(); Quickshell.execDetached([Commands.bluemanManager]); }
                    }

                    Tile {
                        width: parent.tileWidth
                        title: "Night light"
                        active: NightLight.on
                        subtitle: "hyprsunset · " + (NightLight.on ? NightLight.temperature + " K" : "off")
                        onToggled: NightLight.toggle()
                    }

                    Tile {
                        width: parent.tileWidth
                        title: "Do not disturb"
                        active: Notifications.dnd
                        subtitle: Notifications.dnd ? "On" : "Off"
                        onToggled: Notifications.toggleDnd()
                    }
                }

                // 2. Sliders
                Column {
                    width: parent.width
                    topPadding: 4
                    bottomPadding: 4
                    spacing: 12

                    CcSlider {
                        width: parent.width
                        label: "Volume"
                        iconPath: Volume.muted ? Icons.speakerMuted : Icons.speaker
                        iconClickable: true
                        value: Volume.percent
                        dimmed: Volume.muted
                        valueText: Volume.muted ? "Muted" : Math.round(shownValue) + "%"
                        onMoved: v => Volume.set(v)
                        onIconClicked: Volume.toggleMute()
                    }

                    CcSlider {
                        width: parent.width
                        visible: Brightness.available
                        label: "Brightness"
                        iconPath: Icons.sun
                        value: Brightness.percent
                        onMoved: v => Brightness.set(v)
                    }
                }

                // 3. Output devices
                OutputList {
                    width: parent.width
                    onSettingsRequested: {
                        root.close();
                        Quickshell.execDetached([Commands.pavucontrol]);
                    }
                }

                // 4. Notifications (history arrives with phase 5)
                Column {
                    width: parent.width
                    spacing: 8

                    SectionLabel { text: "Notifications" }

                    Text {
                        leftPadding: 2
                        text: "No notifications"
                        color: Theme.color.foregroundMuted
                        font.family: Theme.font.family
                        font.pixelSize: Theme.font.sizeSmall
                    }
                }

                // 5. Power
                PowerRow {
                    id: powerRow
                    width: parent.width
                    onAction: name => root.run(name)
                }
            }

            Loader {
                id: wifiLoader
                active: root.page === "wifi"
                visible: active
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: Theme.cc.padding
                }
                sourceComponent: NetworkPage {
                    width: wifiLoader.width
                    onBack: root.page = "main"
                }
            }
        }
    }
}
