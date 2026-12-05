// The lock screen (board B). Not part of the desktop shell: the lock-screen
// script (quickshell.nix, hypridle's lock_cmd) runs it as its own instance,
// `qs -p <shell>/lock.qml`, and falls back to hyprlock if it fails or dies.
//
// One surface per screen. The focused screen shows the clock, the date, the
// `user@host ❯` prompt and the corner labels (keyboard layout, battery);
// the others show the wallpaper, the dim and the clock. No power buttons.
//
// PAM service `qs-lock` (configuration.nix). On success the content fades
// out, the session unlocks and the process exits.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.UPower
import qs
import qs.components
import qs.login
import qs.services

ShellRoot {
    id: root

    // The screen that shows the prompt (its Hyprland monitor has focus).
    readonly property string promptScreen: Panels.focusedScreen()?.name ?? ""

    // The prompt waiting for PAM's answer, and the password PAM will ask for.
    property Item asker: null
    property string password: ""
    property bool unlocking: false

    signal fadeOut()

    function authenticate(prompt, text) {
        if (pam.active) {               // focus moved screens mid-check
            prompt.reset();
            return;
        }
        asker = prompt;
        password = text;
        if (!pam.start())
            failed();
    }

    function failed() {
        password = "";
        if (asker)
            asker.fail();
    }

    function unlock() {
        password = "";
        if (asker)
            asker.succeed();
        unlocking = true;
        fadeOut();
        unlockTimer.restart();
    }

    PamContext {
        id: pam
        config: "qs-lock"

        // pam_unix asks once for the password; anything else is a failure.
        onPamMessage: {
            if (!responseRequired)
                return;
            if (root.password === "") {
                abort();
                return;
            }
            respond(root.password);
            root.password = "";
        }
        onCompleted: result => {
            if (result === PamResult.Success)
                root.unlock();
            else
                root.failed();
        }
        onError: root.failed()
    }

    // After the content has faded: unlock, then exit (status 0, so the
    // lock-screen script doesn't start hyprlock).
    Timer {
        id: unlockTimer
        interval: Theme.surfaceFadeMs
        onTriggered: {
            sessionLock.locked = false;
            Qt.quit();
        }
    }

    // `qs ipc --pid <pid> call lock locked`: true once the compositor has
    // confirmed the lock (every screen shows a lock surface). The screenshot
    // test waits for it, since the process starts well before that.
    IpcHandler {
        target: "lock"
        function locked(): bool { return sessionLock.secure; }
    }

    WlSessionLock {
        id: sessionLock
        locked: true

        WlSessionLockSurface {
            id: lockSurface

            readonly property bool hasPrompt: screen !== null && screen.name === root.promptScreen

            color: Theme.color.deep

            onHasPromptChanged: if (hasPrompt) prompt.focusInput()

            LoginSurface {
                id: surface
                anchors.fill: parent
                dim: Theme.lock.dim

                Component.onCompleted: show()

                Connections {
                    target: root
                    function onFadeOut() { surface.hide(false); }
                }

                SystemClock {
                    id: clock
                    precision: SystemClock.Minutes
                }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.round(parent.height * Theme.lock.top)

                    // CSS line-height 1: the line box is exactly the font size.
                    Text {
                        id: time
                        anchors.horizontalCenter: parent.horizontalCenter
                        height: Theme.lock.clockSize
                        verticalAlignment: Text.AlignVCenter
                        text: clock.date.toLocaleString(Qt.locale("en_US"), Theme.lock.clockFormat)
                        color: Theme.color.foreground
                        font.family: Theme.font.family
                        font.pixelSize: Theme.lock.clockSize
                        font.weight: Theme.lock.clockWeight
                        font.letterSpacing: Theme.lock.clockSize * Theme.lock.clockLetterSpacing

                        layer.enabled: true
                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: Theme.lock.clockShadow
                            shadowVerticalOffset: Theme.lock.clockShadowY
                            shadowHorizontalOffset: 0
                            blurMax: Theme.lock.clockShadowBlur
                            shadowBlur: 1
                        }
                    }

                    Item { width: 1; height: Theme.lock.dateGap; visible: lockSurface.hasPrompt }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: lockSurface.hasPrompt
                        text: clock.date.toLocaleString(Qt.locale("en_US"), Theme.lock.dateFormat)
                        color: Theme.color.foregroundMuted
                        font.family: Theme.font.family
                        font.pixelSize: Theme.lock.dateSize
                    }

                    Item { width: 1; height: Theme.prompt.gapAboveLock; visible: lockSurface.hasPrompt }

                    Prompt {
                        id: prompt
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: lockSurface.hasPrompt
                        enabled: lockSurface.hasPrompt && !root.unlocking
                        prefix: Session.user + "@" + Session.host
                        lineWidth: Theme.prompt.widthLock
                        successText: "Unlocked"

                        onSubmitted: password => root.authenticate(prompt, password)
                        Component.onCompleted: if (lockSurface.hasPrompt) focusInput()
                    }
                }

                CornerLabel {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.corner.side
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Theme.corner.bottom
                    visible: lockSurface.hasPrompt
                    icon: Icons.keyboard
                    text: Session.keyboard
                }

                CornerLabel {
                    readonly property var dev: UPower.displayDevice

                    anchors.right: parent.right
                    anchors.rightMargin: Theme.corner.side
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Theme.corner.bottom
                    visible: lockSurface.hasPrompt && dev.ready && dev.isLaptopBattery
                    icon: Icons.battery
                    iconSize: Theme.corner.batteryIcon
                    level: dev.percentage
                    text: Math.round(dev.percentage * 100) + "%"
                }
            }
        }
    }
}
