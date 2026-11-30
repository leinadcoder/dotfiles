// The shell prompt shared by the login and lock screens (board C):
//
//   [leinad@coder] ❯ ••••█      one dot per character, a block cursor
//   hint                         Checking… / Wrong password / Caps Lock / …
//
// The password lives in a hidden TextInput; the line is drawn separately and
// left-aligned in a fixed width, so it never re-centres while typing.
//
// The owner does the authentication: on submitted(password) it starts PAM
// (lock) or greetd (login) and answers with fail() or succeed().
//
// States: waiting, typing, checking, wrong, success (`phase`), plus the
// Caps Lock flag. Enter submits (not when empty), Backspace deletes one,
// Esc and Ctrl+U clear; ← / → switch users when switchesUsers is set (the
// login carousel); read-only while checking. A wrong password shakes the
// line once, clears it at once and stays urgent for wrongMs or until a key.
import QtQuick
import qs
import qs.login

FocusScope {
    id: root

    property string prefix: ""                 // "leinad@coder" on the lock screen
    property int lineWidth: Theme.prompt.widthLogin
    property string successText: ""            // "Starting Hyprland…" / "Unlocked"
    property bool switchesUsers: false         // ← / → emit switchUser (login carousel)

    // input | checking | wrong | success
    property string mode: "input"
    readonly property string phase: mode === "input" ? (input.length > 0 ? "typing" : "waiting") : mode

    signal submitted(string password)
    signal switchUser(int step)                // -1 previous, +1 next

    function focusInput() {
        input.forceActiveFocus();
        CapsLock.refresh();
    }

    function fail() {
        input.text = "";
        mode = "wrong";
        shake.restart();
        wrongTimer.restart();
    }

    function succeed() {
        mode = "success";
    }

    function reset() {
        input.text = "";
        wrongTimer.stop();
        mode = "input";
    }

    function submit() {
        if (mode === "checking" || mode === "success" || input.length === 0)
            return;
        mode = "checking";
        submitted(input.text);
    }

    implicitWidth: lineWidth
    implicitHeight: Theme.prompt.height + Theme.prompt.hintGap + Theme.prompt.hintHeight

    onModeChanged: {
        checkingHint = false;
        if (mode === "checking")
            hintDelay.restart();
        else
            hintDelay.stop();
    }

    // --- cursor ----------------------------------------------------------
    property bool blinkOn: true
    property bool checkingHint: false
    property real pulse: 1
    readonly property bool blinking: mode === "input" && !solid.running

    readonly property color cursorColor: phase === "checking" ? Theme.color.accentActive
        : phase === "wrong" ? Theme.color.urgent
        : phase === "success" ? Theme.color.success
        : Theme.color.foreground
    readonly property real cursorOpacity: phase === "checking" ? pulse
        : blinking ? (blinkOn ? 1 : 0)
        : 1

    // Solid while typing; blinking resumes solidAfterKeyMs after the last key.
    Timer { id: solid; interval: Theme.prompt.solidAfterKeyMs }

    Timer {
        interval: Theme.prompt.blinkMs
        repeat: true
        running: root.blinking
        onTriggered: root.blinkOn = !root.blinkOn
        onRunningChanged: root.blinkOn = true
    }

    SequentialAnimation {
        running: root.mode === "checking"
        loops: Animation.Infinite
        onRunningChanged: if (!running) root.pulse = 1
        NumberAnimation {
            target: root; property: "pulse"
            from: 1; to: Theme.prompt.pulseMin
            duration: Theme.prompt.pulseMs / 2
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: root; property: "pulse"
            from: Theme.prompt.pulseMin; to: 1
            duration: Theme.prompt.pulseMs / 2
            easing.type: Easing.InOutSine
        }
    }

    // "Checking…" only if the check takes longer than checkingHintDelayMs.
    Timer {
        id: hintDelay
        interval: Theme.prompt.checkingHintDelayMs
        onTriggered: root.checkingHint = true
    }

    Timer {
        id: wrongTimer
        interval: Theme.prompt.wrongMs
        onTriggered: if (root.mode === "wrong") root.mode = "input"
    }

    // --- shake: keyframes 0 → −10 → +9 → −6 → +3 → 0, ease-in-out each ----
    property real shakeT: 1
    readonly property real shakeX: {
        const k = Theme.prompt.shakeKeyframes;
        const n = k.length - 1;
        const t = Math.max(0, Math.min(1, shakeT)) * n;
        const i = Math.min(Math.floor(t), n - 1);
        const f = t - i;
        const e = f < 0.5 ? 2 * f * f : 1 - Math.pow(-2 * f + 2, 2) / 2;
        return k[i] + (k[i + 1] - k[i]) * e;
    }

    NumberAnimation {
        id: shake
        target: root; property: "shakeT"
        from: 0; to: 1
        duration: Theme.prompt.shakeMs
    }

    // --- the line ----------------------------------------------------------
    // Dots shown: as many as fit in lineWidth (the newest ones), so a long
    // password never pushes the cursor out of the line.
    TextMetrics {
        id: dotMetrics
        font.family: Theme.font.mono
        font.pixelSize: Theme.prompt.size
        text: Theme.prompt.dot
    }

    readonly property int maxDots: {
        const used = prefixText.implicitWidth + (prefix !== "" ? Theme.prompt.prefixGap : 0)
            + glyphText.implicitWidth + Theme.prompt.glyphGap
            + Theme.prompt.cursorGap + Theme.prompt.cursorWidth;
        const step = dotMetrics.advanceWidth + Theme.prompt.dotSpacing;
        return step > 0 ? Math.max(0, Math.floor((lineWidth - used) / step)) : 0;
    }
    readonly property int shownDots: Math.min(input.length, maxDots)

    Item {
        id: line
        width: root.lineWidth
        height: Theme.prompt.height
        transform: Translate { x: root.shakeX }

        Row {
            anchors.verticalCenter: parent.verticalCenter

            Text {
                id: prefixText
                anchors.verticalCenter: parent.verticalCenter
                visible: root.prefix !== ""
                text: root.prefix
                color: Theme.color.accentActive
                font.family: Theme.font.mono
                font.pixelSize: Theme.prompt.size
            }
            Item { width: root.prefix !== "" ? Theme.prompt.prefixGap : 0; height: 1 }

            Text {
                id: glyphText
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.prompt.glyph
                color: Theme.color.accentActive
                font.family: Theme.font.mono
                font.pixelSize: Theme.prompt.size
            }
            Item { width: root.shownDots > 0 ? Theme.prompt.glyphGap : 0; height: 1 }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.shownDots > 0
                text: Theme.prompt.dot.repeat(root.shownDots)
                color: Theme.color.foreground
                font.family: Theme.font.mono
                font.pixelSize: Theme.prompt.size
                font.letterSpacing: Theme.prompt.dotSpacing
            }
            Item {
                width: root.shownDots > 0 ? Theme.prompt.cursorGap : Theme.prompt.cursorGapEmpty
                height: 1
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Theme.prompt.cursorWidth
                height: Theme.prompt.cursorHeight
                radius: Theme.prompt.cursorRadius
                color: root.cursorColor
                opacity: root.cursorOpacity
            }
        }

        // The real input: invisible, over the line so a click focuses it.
        TextInput {
            id: input
            anchors.fill: parent
            opacity: 0
            focus: true
            echoMode: TextInput.Password
            readOnly: root.mode === "checking" || root.mode === "success"
            selectByMouse: false
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase

            Accessible.role: Accessible.EditableText
            Accessible.name: "Password"
            Accessible.passwordEdit: true

            onTextChanged: solid.restart()

            Keys.onPressed: event => {
                // Any key ends the Wrong state.
                if (root.mode === "wrong") {
                    wrongTimer.stop();
                    root.mode = "input";
                }
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    root.submit();
                    event.accepted = true;
                } else if (root.switchesUsers && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
                    if (!readOnly)
                        root.switchUser(event.key === Qt.Key_Left ? -1 : 1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Escape
                           || (event.key === Qt.Key_U && (event.modifiers & Qt.ControlModifier))) {
                    if (!readOnly)
                        text = "";
                    event.accepted = true;
                }
            }
            Keys.onReleased: event => {
                if (event.key === Qt.Key_CapsLock)
                    CapsLock.refresh();
            }
        }
    }

    // --- the hint ------------------------------------------------------------
    Text {
        anchors.top: line.bottom
        anchors.topMargin: Theme.prompt.hintGap
        width: root.lineWidth
        height: Theme.prompt.hintHeight
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        font.family: Theme.font.family
        font.pixelSize: Theme.prompt.hintSize

        text: root.phase === "wrong" ? "Wrong password"
            : root.phase === "success" ? root.successText
            : root.phase === "checking" && root.checkingHint ? "Checking…"
            : CapsLock.on ? "⇪  Caps Lock is on"
            : ""
        color: root.phase === "wrong" ? Theme.color.urgent
            : root.phase === "success" ? Theme.color.success
            : root.phase === "checking" && root.checkingHint ? Theme.color.foregroundMuted
            : Theme.color.warning
    }
}
