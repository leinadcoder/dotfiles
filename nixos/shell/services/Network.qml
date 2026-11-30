// Wi-Fi state and actions through nmcli. `nmcli monitor` prints a line on
// every NetworkManager change; each burst triggers one refresh.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property bool wifiEnabled: false
    property bool hasWifi: false
    property string ssid: ""              // connected Wi-Fi network
    property int signal: 0                // its strength, 0-100
    property bool wired: false            // ethernet connected

    // Network list (filled by scan()).
    property var networks: []             // [{ ssid, signal, secure, active }]
    property bool scanning: false
    property string connecting: ""        // SSID being connected to
    property string error: ""

    property var saved: []                // names of saved Wi-Fi connections

    function setWifi(on) {
        Quickshell.execDetached([Commands.nmcli, "radio", "wifi", on ? "on" : "off"]);
    }

    function refresh() {
        if (!deviceProc.running) deviceProc.running = true;
        if (!radioProc.running) radioProc.running = true;
        if (!signalProc.running) signalProc.running = true;
    }

    function scan() {
        if (scanProc.running) return;
        scanning = true;
        scanProc.running = true;
        if (!savedProc.running) savedProc.running = true;
    }

    // Saved network: bring it up. Open network: connect. Secured, unsaved:
    // try anyway (nm-applet, the session's secret agent, asks for the
    // password); if that fails, open the connection editor.
    function connect(net) {
        if (connectProc.running) return;
        error = "";
        connecting = net.ssid;
        connectProc.secure = net.secure;
        connectProc.command = saved.includes(net.ssid)
            ? [Commands.nmcli, "connection", "up", "id", net.ssid]
            : [Commands.nmcli, "device", "wifi", "connect", net.ssid];
        connectProc.running = true;
    }

    function openSettings() {
        Quickshell.execDetached([Commands.nmConnectionEditor]);
    }

    // nmcli -t escapes ':' and '\' inside fields with a backslash.
    function fields(line) {
        const out = [];
        let cur = "";
        for (let i = 0; i < line.length; i++) {
            const ch = line[i];
            if (ch === "\\" && i + 1 < line.length) { cur += line[++i]; continue; }
            if (ch === ":") { out.push(cur); cur = ""; continue; }
            cur += ch;
        }
        out.push(cur);
        return out;
    }

    Process {
        id: deviceProc
        command: [Commands.nmcli, "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                let ssid = "", wired = false, hasWifi = false;
                for (const line of text.split("\n")) {
                    const [type, state, conn] = root.fields(line);
                    if (type === "wifi") {
                        hasWifi = true;
                        if (state === "connected") ssid = conn;
                    } else if (type === "ethernet" && state === "connected") {
                        wired = true;
                    }
                }
                root.ssid = ssid;
                root.wired = wired;
                root.hasWifi = hasWifi;
            }
        }
    }

    // Signal of the network in use, from NetworkManager's last scan (no rescan).
    Process {
        id: signalProc
        command: [Commands.nmcli, "-t", "-f", "IN-USE,SIGNAL", "device", "wifi", "list", "--rescan", "no"]
        stdout: StdioCollector {
            onStreamFinished: {
                const line = text.split("\n").find(l => l.startsWith("*"));
                root.signal = line ? (parseInt(root.fields(line)[1]) || 0) : 0;
            }
        }
    }

    // Signal strength changes without NetworkManager events.
    Timer {
        interval: 30000
        repeat: true
        running: root.ssid !== ""
        onTriggered: if (!signalProc.running) signalProc.running = true
    }

    Process {
        id: radioProc
        command: [Commands.nmcli, "-t", "-f", "WIFI", "general"]
        stdout: StdioCollector {
            onStreamFinished: root.wifiEnabled = text.trim() === "enabled"
        }
    }

    Process {
        id: scanProc
        command: [Commands.nmcli, "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list", "--rescan", "auto"]
        stdout: StdioCollector {
            onStreamFinished: {
                const best = {};
                for (const line of text.split("\n")) {
                    const [inUse, ssid, signal, security] = root.fields(line);
                    if (!ssid) continue;
                    const net = { ssid, signal: parseInt(signal) || 0, secure: !!security && security !== "--", active: inUse === "*" };
                    const prev = best[ssid];
                    if (!prev || net.active || (!prev.active && net.signal > prev.signal))
                        best[ssid] = net;
                }
                root.networks = Object.values(best).sort((a, b) => (b.active - a.active) || (b.signal - a.signal));
                root.scanning = false;
            }
        }
        onExited: root.scanning = false
    }

    Process {
        id: savedProc
        command: [Commands.nmcli, "-t", "-f", "NAME,TYPE", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: root.saved = text.split("\n")
                .map(l => root.fields(l))
                .filter(f => f[1] === "802-11-wireless")
                .map(f => f[0])
        }
    }

    Process {
        id: connectProc
        property bool secure: false
        stderr: StdioCollector { id: connectErr }
        onExited: code => {
            if (code !== 0) {
                root.error = connectErr.text.trim().split("\n").pop() || "Connection failed";
                if (secure) root.openSettings();
            }
            root.connecting = "";
            root.refresh();
            root.scan();
        }
    }

    Process {
        id: monitorProc
        running: true
        // Dies with the shell (see Commands.setpriv).
        command: [Commands.setpriv, "--pdeathsig", "TERM", "--", Commands.nmcli, "monitor"]
        stdout: SplitParser { onRead: settle.restart() }
        onExited: monitorRetry.start()
    }

    Timer { id: settle; interval: 300; onTriggered: root.refresh() }
    Timer { id: monitorRetry; interval: 2000; onTriggered: monitorProc.running = true }

    Component.onCompleted: refresh()
}
