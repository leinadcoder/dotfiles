// Right side of the bar: volume (Windows scale), battery, notification dot,
// clock. No Wi-Fi or Bluetooth icons; those belong in the control centre.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs
import qs.services

Row {
    id: root

    spacing: Theme.bar.gap

    // ---- Volume ---------------------------------------------------------
    BarModule {
        id: volume

        property int wheelDelta: 0

        text: !Volume.ready ? "" : Volume.muted ? "Muted" : Volume.percent + "%"
        textColor: Volume.muted ? Theme.color.foregroundMuted : Theme.color.foreground
        visible: Volume.ready
        open: audioMenu.running

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                Volume.toggleMute();
            else if (!audioMenu.running)
                audioMenu.running = true;
        }

        // One 2% step per wheel notch (120); touchpads send smaller deltas,
        // so accumulate instead of stepping on every event.
        onScrolled: wheel => {
            wheelDelta += wheel.angleDelta.y;
            while (wheelDelta >= 120) { Volume.up(2); wheelDelta -= 120; }
            while (wheelDelta <= -120) { Volume.down(2); wheelDelta += 120; }
        }

        Process { id: audioMenu; command: [Commands.audioMenu] }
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
        open: powerMenu.running

        onClicked: if (!powerMenu.running) powerMenu.running = true

        Process { id: powerMenu; command: [Commands.powerMenu] }
    }

    // ---- Notification dot (swaync until phase 5) -------------------------
    Item {
        id: notifications

        property bool unread: false

        visible: unread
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
            onClicked: Quickshell.execDetached([Commands.swayncClient, "-t"])
        }

        // swaync prints its state as one JSON line per change; "alt" ends in
        // "notification" while there is something unread.
        Process {
            id: swaync
            running: true
            command: [Commands.swayncClient, "-swb"]
            stdout: SplitParser {
                onRead: line => {
                    try {
                        notifications.unread = (JSON.parse(line).alt ?? "").endsWith("notification");
                    } catch (e) {}
                }
            }
            onExited: swayncRetry.start()
        }

        Timer { id: swayncRetry; interval: 2000; onTriggered: swaync.running = true }
    }

    // ---- Clock ----------------------------------------------------------
    BarModule {
        padX: Theme.bar.pillPaddingX
        text: clock.date.toLocaleString(Qt.locale("en_US"), "ddd dd MMM   HH:mm")
        open: controlMenu.running

        // Stub until the control centre (phase 4): one rofi menu that
        // reaches Network, Audio and Power.
        onClicked: if (!controlMenu.running) controlMenu.running = true

        SystemClock { id: clock; precision: SystemClock.Minutes }
        Process { id: controlMenu; command: [Commands.controlMenu] }
    }
}
