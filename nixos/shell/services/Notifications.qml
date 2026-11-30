// The shell's notification server (owns org.freedesktop.Notifications).
//
// Every notification is tracked (kept) so it shows in the control centre's
// history; `popups` is the newest few still on screen. Opening the control
// centre marks everything read and clears the popups. Do not disturb hides
// popups except critical ones; notifications still reach the history.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.services

Singleton {
    id: root

    readonly property int maxPopups: 3
    readonly property int maxHistory: 50
    readonly property int defaultTimeout: 5000   // ms, when the app sets none

    property bool dnd: false
    property bool unread: false
    property var popups: []                      // newest first

    // Newest first; transient notifications never enter the history.
    readonly property var history: server.trackedNotifications.values
        .filter(n => !n.transient)
        .reverse()

    function toggleDnd() { dnd = !dnd; }

    function isCritical(n) { return n.urgency === NotificationUrgency.Critical; }

    function hidePopup(n) {
        popups = popups.filter(p => p && p !== n);
        // A transient notification lives only as long as its popup.
        if (n && n.transient) n.expire();
    }

    // Click on a card: run its default action if it has one, then drop the
    // popup (the notification stays in the history unless the action
    // closes it).
    function activate(n) {
        const def = n.actions.find(a => a.identifier === "default");
        if (def) def.invoke();
        hidePopup(n);
    }

    function clearAll() {
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss();
        popups = [];
    }

    NotificationServer {
        id: server

        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: false               // plain text only
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true;

            const kept = server.trackedNotifications.values;
            if (kept.length > root.maxHistory)
                kept[0].dismiss();

            if (Panels.controlCentreOpen)
                return;                          // visible in the history already
            if (!n.transient)
                root.unread = true;
            if (root.dnd && !root.isCritical(n))
                return;

            const shown = root.popups.filter(p => p);
            root.popups = [n].concat(shown).slice(0, root.maxPopups);
        }
    }

    // `qs ipc call notifications clear|toggleDnd`
    IpcHandler {
        target: "notifications"
        function clear(): void { root.clearAll(); }
        function toggleDnd(): void { root.toggleDnd(); }
    }

    Connections {
        target: Panels
        function onControlCentreOpenChanged() {
            if (Panels.controlCentreOpen) {
                root.unread = false;
                for (const p of root.popups.filter(p => p && p.transient))
                    p.expire();
                root.popups = [];
            }
        }
    }
}
