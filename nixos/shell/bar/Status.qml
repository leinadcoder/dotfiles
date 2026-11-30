// Right side of the bar: volume (Windows scale), Wi-Fi, battery,
// notifications, clock, each with an icon. Every module opens the control
// centre on this screen; the module that opened it gets the active pill.
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower
import qs
import qs.components
import qs.services

Row {
    id: root

    required property var barScreen

    function isOpenFrom(module) {
        return Panels.controlCentreOpen
            && Panels.controlCentreScreen === barScreen
            && Panels.openedFrom === module;
    }

    spacing: Theme.bar.gap

    // ---- Volume ---------------------------------------------------------
    BarModule {
        property real wheelDelta: 0

        text: Volume.ready ? Volume.percent + "%" : ""
        textColor: Volume.muted ? Theme.color.foregroundMuted : Theme.color.foreground
        iconPath: Volume.icon
        visible: Volume.ready
        open: root.isOpenFrom("volume")

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                Volume.toggleMute();
            else
                Panels.toggleControlCentre(root.barScreen, "volume");
        }

        // A mouse wheel steps 2% per notch (angleDelta 120). A touchpad
        // sends small pixel deltas, so it steps 2% per 20 px of finger
        // travel. Up = louder, as in Waybar.
        onScrolled: wheel => {
            const touchpad = wheel.pixelDelta.y !== 0;
            const unit = touchpad ? 20 : 120;
            wheelDelta += touchpad ? wheel.pixelDelta.y : wheel.angleDelta.y;
            while (wheelDelta >= unit) { Volume.up(2); wheelDelta -= unit; }
            while (wheelDelta <= -unit) { Volume.down(2); wheelDelta += unit; }
        }
    }

    // ---- Network --------------------------------------------------------
    // Wi-Fi strength (1-3 arcs), crossed out when Wi-Fi is off, dimmed when
    // on but not connected; the Ethernet icon while a cable is connected.
    BarModule {
        visible: Network.hasWifi || Network.wired
        open: root.isOpenFrom("network")
        iconDelegate: WifiIcon {
            wired: Network.wired
            off: !Network.wifiEnabled
            level: Network.ssid === "" ? 0
                : Network.signal >= 67 ? 3
                : Network.signal >= 34 ? 2
                : 1
        }

        onClicked: Panels.toggleControlCentre(root.barScreen, "network")
    }

    // ---- Bluetooth ------------------------------------------------------
    // Bright while a device is connected, dimmed when on with nothing
    // connected, crossed out when off; hidden without an adapter.
    BarModule {
        readonly property var adapter: Bluetooth.defaultAdapter
        readonly property bool connected: !!adapter && adapter.enabled
            && adapter.devices.values.some(d => d.connected)

        visible: !!adapter
        open: root.isOpenFrom("bluetooth")
        iconPath: adapter && adapter.enabled ? Icons.bluetooth : Icons.bluetoothOff
        iconColor: connected ? Theme.color.foreground : Theme.color.inactive

        onClicked: Panels.toggleControlCentre(root.barScreen, "bluetooth")
    }

    // ---- Battery --------------------------------------------------------
    BarModule {
        id: battery

        readonly property var dev: UPower.displayDevice
        readonly property int percent: Math.round(dev.percentage * 100)
        readonly property bool charging: dev.state === UPowerDeviceState.Charging
                                      || dev.state === UPowerDeviceState.FullyCharged

        visible: dev.ready && dev.isLaptopBattery
        text: percent + "%"
        iconDelegate: BatteryIcon {
            percent: battery.percent
            charging: battery.charging
        }
        textColor: charging ? Theme.color.foreground
                 : percent <= 15 ? Theme.color.urgent
                 : percent <= 30 ? Theme.color.warning
                 : Theme.color.foreground
        bold: !charging && percent <= 15
        open: root.isOpenFrom("battery")

        onClicked: Panels.toggleControlCentre(root.barScreen, "battery")
    }

    // ---- Notifications --------------------------------------------------
    // Bell, with a dot while something is unread; crossed out on Do not disturb.
    BarModule {
        open: root.isOpenFrom("notifications")
        iconDelegate: Item {
            implicitWidth: Theme.bar.iconSize
            implicitHeight: Theme.bar.iconSize

            Icon {
                anchors.fill: parent
                size: Theme.bar.iconSize
                path: Notifications.dnd ? Icons.bellOff : Icons.bell
                color: Notifications.dnd ? Theme.color.foregroundMuted : Theme.color.foreground
            }

            Rectangle {
                visible: Notifications.unread
                anchors {
                    right: parent.right
                    top: parent.top
                    rightMargin: -1
                    topMargin: -1
                }
                width: Theme.bar.badge
                height: width
                radius: width / 2
                color: Theme.color.accentActive
                border.width: 1
                border.color: Theme.color.background
            }
        }

        onClicked: Panels.toggleControlCentre(root.barScreen, "notifications")
    }

    // ---- Clock ----------------------------------------------------------
    BarModule {
        padX: Theme.bar.pillPaddingX
        text: clock.date.toLocaleString(Qt.locale("en_US"), "ddd dd MMM   HH:mm")
        open: root.isOpenFrom("clock")

        onClicked: Panels.toggleControlCentre(root.barScreen, "clock")

        SystemClock { id: clock; precision: SystemClock.Minutes }
    }
}
