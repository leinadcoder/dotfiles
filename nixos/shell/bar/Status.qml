// Right side of the bar: volume (Windows scale), battery, notification dot,
// clock. No Wi-Fi or Bluetooth icons; those live in the control centre.
// Clock, volume and battery open the control centre on this screen; the
// module that opened it gets the active pill.
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs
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

        text: !Volume.ready ? "" : Volume.muted ? "Muted" : Volume.percent + "%"
        textColor: Volume.muted ? Theme.color.foregroundMuted : Theme.color.foreground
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

    // ---- Battery --------------------------------------------------------
    BarModule {
        readonly property var dev: UPower.displayDevice
        readonly property int percent: Math.round(dev.percentage * 100)
        readonly property bool charging: dev.state === UPowerDeviceState.Charging
                                      || dev.state === UPowerDeviceState.FullyCharged

        visible: dev.ready && dev.isLaptopBattery
        text: percent + "%"
        textColor: charging ? Theme.color.foreground
                 : percent <= 15 ? Theme.color.urgent
                 : percent <= 30 ? Theme.color.warning
                 : Theme.color.foreground
        bold: !charging && percent <= 15
        open: root.isOpenFrom("battery")

        onClicked: Panels.toggleControlCentre(root.barScreen, "battery")
    }

    // ---- Notification dot (unread) ----------------------------------------
    Item {
        visible: Notifications.unread
        implicitWidth: Theme.bar.wsSize
        implicitHeight: Theme.bar.height

        Rectangle {
            anchors.centerIn: parent
            width: Theme.bar.wsSize
            height: width
            radius: width / 2
            color: Theme.color.accentActive
        }

        MouseArea {
            anchors.centerIn: parent
            width: Theme.bar.pillHeight
            height: Theme.bar.pillHeight
            cursorShape: Qt.PointingHandCursor
            onClicked: Panels.toggleControlCentre(root.barScreen, "clock")
        }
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
