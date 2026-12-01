// The login screen (board A; the board D carousel with two or more users).
// greetd runs a greeter-only Hyprland (modules/greeter.nix), which runs
// `qs -p <shell>/greeter.qml`; Greeter.qml (generated there) lists the users
// and the session command. Hyprland is the only session: no picker.
//
// One overlay per screen. The focused screen shows the date and time, the
// avatar, the name, the `❯` prompt, the keyboard layout and the power
// buttons; the others show the wallpaper and the dim only.
//
// greetd: createSession(user) -> answer the secret prompt with the password
// -> readyToLaunch: success, fade the content AND the dim out (the last frame
// is the bare wallpaper, which the desktop starts on), then launch. A failed
// password is the prompt's wrong state; the next try creates a new session.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import qs
import qs.components
import qs.login
import qs.services

ShellRoot {
    id: root

    readonly property var users: Greeter.users
    property int index: 0
    readonly property var user: users[index]

    // The screen that shows the prompt (its Hyprland monitor has focus).
    readonly property string promptScreen: Panels.focusedScreen()?.name ?? ""

    property Item asker: null                  // the prompt waiting for greetd
    property bool waiting: false               // asker has no answer yet
    property string password: ""
    property bool recreate: false              // create a session once the old one is cancelled
    property bool launching: false

    signal fadeOut()
    signal resetPrompts()

    function select(delta) {
        if (users.length < 2 || launching || Greetd.state !== GreetdState.Inactive)
            return;
        index = ((index + delta) % users.length + users.length) % users.length;
        resetPrompts();                        // switching clears what was typed
    }

    function login(prompt, text) {
        asker = prompt;
        password = text;
        waiting = true;
        if (Greetd.state === GreetdState.Inactive) {
            Greetd.createSession(user.name);
        } else {
            recreate = true;
            Greetd.cancelSession();
        }
    }

    function failed() {
        password = "";
        waiting = false;
        if (asker)
            asker.fail();
    }

    function ready() {
        password = "";
        waiting = false;
        launching = true;
        if (asker)
            asker.succeed();
        lastUser.setText(user.name + "\n");
        fadeOut();
        launchTimer.restart();
    }

    Connections {
        target: Greetd

        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (!responseRequired)
                return;                        // info or error text
            if (echoResponse || root.password === "") {
                // Only a password prompt is expected (pam_unix).
                root.failed();
                Greetd.cancelSession();
                return;
            }
            Greetd.respond(root.password);
            root.password = "";
        }

        function onAuthFailure(message) {
            root.failed();
        }

        function onError(error) {
            console.warn("greetd:", error);
            root.failed();
        }

        function onReadyToLaunch() {
            root.ready();
        }

        function onStateChanged() {
            if (Greetd.state !== GreetdState.Inactive)
                return;
            if (root.recreate) {
                root.recreate = false;
                Greetd.createSession(root.user.name);
            } else if (root.waiting) {
                // Quickshell dropped the session without an answer (it
                // cancels on a reply it cannot read): never leave the prompt
                // checking forever; clear it so the password can be retyped.
                console.warn("greetd: the session ended without an answer");
                root.password = "";
                root.waiting = false;
                if (root.asker)
                    root.asker.reset();
            }
        }
    }

    // After the fade: start the session. Quickshell exits once greetd has
    // it, and the greeter's Hyprland exits after Quickshell.
    Timer {
        id: launchTimer
        interval: Theme.surfaceFadeMs
        onTriggered: Greetd.launch(Greeter.sessionCommand, Greeter.sessionEnv)
    }

    // The last user to log in is selected first.
    FileView {
        id: lastUser
        path: Greeter.lastUserFile
        blockLoading: true
        blockWrites: true
        printErrors: false
    }

    Component.onCompleted: {
        const name = lastUser.text().trim();
        const i = users.findIndex(u => u.name === name);
        if (i >= 0)
            index = i;
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: window

            required property var modelData
            readonly property bool hasPrompt: modelData.name === root.promptScreen

            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: Theme.color.deep

            WlrLayershell.namespace: "qs-greeter"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: hasPrompt ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            onHasPromptChanged: if (hasPrompt) prompt.focusInput()

            LoginSurface {
                id: surface
                anchors.fill: parent
                dim: Theme.login.dim

                Component.onCompleted: show()

                Connections {
                    target: root
                    function onFadeOut() { surface.hide(true); }
                    function onResetPrompts() { prompt.reset(); }
                }

                SystemClock {
                    id: clock
                    precision: SystemClock.Minutes
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Theme.login.clockTop
                    visible: window.hasPrompt
                    text: clock.date.toLocaleString(Qt.locale("en_US"), Theme.login.clockFormat)
                    color: Theme.color.foregroundMuted
                    font.family: Theme.font.family
                    font.pixelSize: Theme.login.clockSize
                    font.letterSpacing: Theme.login.clockSize * Theme.login.clockLetterSpacing
                }

                Column {
                    readonly property bool carousel: root.users.length > 1

                    anchors.horizontalCenter: parent.horizontalCenter
                    // The avatar's top sits at login.top either way; the
                    // carousel's strip is taller than the avatar.
                    y: Math.round(parent.height * Theme.login.top)
                        - (carousel ? (Theme.login.stripHeight - Theme.login.avatarSize) / 2 : 0)
                    visible: window.hasPrompt

                    Avatar {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: !parent.carousel
                        picture: root.user.avatar
                        initial: root.user.description.charAt(0).toUpperCase()
                    }

                    UserCarousel {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: parent.carousel
                        users: root.users
                        index: root.index
                        onStep: delta => root.select(delta)
                    }

                    Item { width: 1; height: Theme.login.nameGap }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.user.description
                        color: Theme.color.foreground
                        font.family: Theme.font.family
                        font.pixelSize: Theme.login.nameSize
                        font.weight: Theme.login.nameWeight
                    }

                    Item { width: 1; height: Theme.prompt.gapAboveLogin }

                    Prompt {
                        id: prompt
                        anchors.horizontalCenter: parent.horizontalCenter
                        enabled: window.hasPrompt && !root.launching
                        lineWidth: Theme.prompt.widthLogin
                        successText: "Starting Hyprland…"
                        switchesUsers: parent.carousel

                        onSubmitted: password => root.login(prompt, password)
                        onSwitchUser: step => root.select(step)
                        Component.onCompleted: if (window.hasPrompt) focusInput()
                    }

                    // Pips: pipTop under the prompt line (the hint row sits between).
                    Item {
                        width: 1
                        height: Theme.login.pipTop - Theme.prompt.hintGap - Theme.prompt.hintHeight
                        visible: parent.carousel
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: parent.carousel
                        spacing: Theme.login.pipGap

                        Repeater {
                            model: root.users.length

                            Rectangle {
                                required property int index
                                width: Theme.login.pipSize
                                height: Theme.login.pipSize
                                radius: width / 2
                                color: index === root.index ? Theme.color.accentActive : Theme.color.inactive
                            }
                        }
                    }
                }

                CornerLabel {
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.corner.side
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Theme.corner.bottom
                    visible: window.hasPrompt
                    icon: Icons.keyboard
                    text: Greeter.keyboard
                }

                PowerButtons {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.login.powerRight
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Theme.login.powerBottom
                    visible: window.hasPrompt
                    enabled: !root.launching

                    onAction: name => Quickshell.execDetached(
                        [Commands.systemctl, name === "restart" ? "reboot" : "poweroff"])
                    onEscaped: prompt.focusInput()
                }
            }
        }
    }
}
