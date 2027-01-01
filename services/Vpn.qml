// VPN connections (OpenVPN and the like, WireGuard) through NetworkManager. Quickshell's Networking knows only Wi-Fi and
// cables, so the list comes from nmcli, and gdbus tells when it changed. Connecting goes over D-Bus and not through
// `nmcli connection up`: that one offers itself as the program that asks for passwords, in the place of the real one.
// Nothing here asks for, sees or writes a password.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../utils/Vpn.js" as Logic

Singleton {
    id: root
    property bool available: false           // is nmcli installed?
    property bool running: false             // does NetworkManager answer?
    property bool editor: false              // is nm-connection-editor installed?
    property var known: []                   // see parse() in utils/Vpn.js
    property var starting: ({})              // uuid -> "asked" to connect, or "placed": NetworkManager said yes
    property var errors: ({})                // uuid -> what went wrong the last time, in plain words
    readonly property var list: known.map(v => v.state === "off" && starting[v.uuid] ? Object.assign({}, v, { state: "connecting" }) : v)
    readonly property bool any: list.length > 0
    readonly property var connected: list.filter(v => v.state === "on")
    readonly property bool on: connected.length > 0
    readonly property bool busy: list.some(v => v.state === "connecting" || v.state === "ending")
    readonly property string words: Logic.summary(list, errors)
    property var watch: ({})                 // how connections end, see utils/Vpn.js

    function nameOf(uuid) { return known.find(v => v.uuid === uuid)?.name ?? "The VPN"; }
    function put(map, key, value) {          // a changed copy, so that bindings notice
        const next = Object.assign({}, map);
        if (value === undefined) delete next[key]; else next[key] = value;
        return next;
    }
    function fail(uuid, text) {
        starting = put(starting, uuid); errors = put(errors, uuid, text);
        Toasts.show("key", "VPN not connected: " + nameOf(uuid), text, "warning");
    }

    // ---------- switching ----------
    function connect(uuid) {
        const it = list.find(v => v.uuid === uuid);
        if (!it || it.state !== "off") return;
        errors = put(errors, uuid); starting = put(starting, uuid, "asked");
        // The connection is looked up by its UUID right before: a path from an old list could be another one by now.
        run(["sh", "-c", 'nm() { o=$1; i=$2; shift 2; busctl --system --timeout=120 call org.freedesktop.NetworkManager "$o" "$i" "$@"; }; '
            + 'c=$(nm /org/freedesktop/NetworkManager/Settings org.freedesktop.NetworkManager.Settings GetConnectionByUuid s "$1") || exit 1; c=${c#*\\"}; '
            + 'nm /org/freedesktop/NetworkManager org.freedesktop.NetworkManager ActivateConnection ooo "${c%\\"*}" / /', "sh", uuid], (code, out, err) => {
            const path = /"(\/[^"]*)"/.exec(out)?.[1] ?? "";
            if (!starting[uuid]) { if (code === 0) stop(uuid); return; }      // cancelled in the meantime
            if (code !== 0 || path === "") { fail(uuid, Logic.callError(err)); return; }
            starting = put(starting, uuid, "placed");
            judge(Logic.know(watch, path, uuid, false));
            refresh();
        });
    }
    function disconnect(uuid) {
        errors = put(errors, uuid);
        const asked = starting[uuid] === "asked";       // then connect() stops it when NetworkManager has answered
        starting = put(starting, uuid);
        if (!asked) stop(uuid);
    }
    function stop(uuid) {
        run(["nmcli", "-w", "10", "connection", "down", "uuid", uuid], (code, out, err) => {
            if (code !== 0 && known.some(v => v.uuid === uuid && v.state === "on")) Toasts.show("key", "VPN still on", nameOf(uuid) + ": " + Logic.callError(err), "warning");
            refresh();
        });
    }
    function flip(uuid) { if (list.find(v => v.uuid === uuid)?.state === "off") connect(uuid); else disconnect(uuid); }
    // One switch for all of them: off when something is on or connecting, else the last used one.
    function toggle() {
        const active = list.filter(v => v.state === "on" || v.state === "connecting");
        if (active.length) for (const v of active) disconnect(v.uuid);
        else if (!busy) turnOn();
    }
    function turnOn() { const last = Logic.lastUsed(list); if (last && !on && !busy) connect(last.uuid); }
    function turnOff() { for (const v of list) if (v.state === "on" || v.state === "connecting") disconnect(v.uuid); }

    // ---------- what NetworkManager says ----------
    function judge(end) {
        if (!end) return;
        refresh();
        if (end.how === "asked") { starting = put(starting, end.uuid); return; }
        const it = known.find(v => v.uuid === end.uuid), text = Logic.why(end.reason, end.how, it?.wireguard ?? false);
        if (end.how === "failed") {          // one that another program started: that program says so itself
            if (starting[end.uuid]) fail(end.uuid, text); else errors = put(errors, end.uuid, text);
            return;
        }
        starting = put(starting, end.uuid);
        errors = put(errors, end.uuid, "Disconnected by itself. " + text);
        Toasts.show("key", "VPN disconnected: " + nameOf(end.uuid), text + " Your traffic no longer goes through it.", "warning");
    }
    function hear(line) {
        const e = Logic.event(line);
        if (!e) return;
        if (e.kind === "state") judge(Logic.note(watch, e.path, e.state, e.reason));
        if (e.kind === "gone") {
            const were = Logic.lost(watch);
            running = false; starting = {};
            if (were.length) Toasts.show("key", "VPN may be off", "NetworkManager stopped, so " + were.map(nameOf).join(" and ") + " may no longer be connected.", "warning");
        }
        refresh();
    }
    function refresh() { soon.start(); }     // one signal seldom comes alone
    Timer { id: soon; interval: 60; onTriggered: { if (lister.running) root.again = true; else lister.running = true; } }
    property bool again: false
    function take(code, text) {
        available = code !== 127; running = code === 0;
        if (available && !monitor.running && !retry.running) monitor.running = true;
        if (code === 0) {
            const next = Logic.parse(text);
            let had = starting;
            for (const v of next) {
                if (v.state === "on" && had[v.uuid]) Toasts.show("key", "VPN connected", v.name);
                if (v.state === "on") { had = put(had, v.uuid); if (errors[v.uuid]) errors = put(errors, v.uuid); }
            }
            known = next; starting = had;
            if (!unheard().length) silent.stop(); else if (!silent.running) silent.start();
            for (const v of next) if (v.active !== "") judge(Logic.know(watch, v.active, v.uuid, v.state === "on", v.external));
        } else if (code !== 124) known = [];
        if (again) { again = false; refresh(); }
    }
    // Without gdbus nothing tells that an attempt is over: look now and then while there is one, and notice that it is gone.
    Timer { running: root.busy && !monitor.running; interval: 2000; repeat: true; onTriggered: root.refresh() }
    function unheard() { return known.filter(v => v.state === "off" && starting[v.uuid] === "placed"); }
    Timer { id: silent; interval: 1500; onTriggered: root.unheard().forEach(v => root.fail(v.uuid, Logic.why(0, "failed", v.wireguard))) }
    readonly property var plain: ({ LC_ALL: "C.UTF-8", LANGUAGE: "" })      // nmcli's own words, but names as they are
    Process {
        id: lister
        running: true
        environment: root.plain
        command: ["sh", "-c", 'command -v nmcli >/dev/null || exit 127; timeout 20 nmcli -t -f CON-UUID,STATE device status; echo --; exec timeout 20 nmcli -t -e yes -f "$1" connection show', "sh", Logic.fields]
        stdout: StdioCollector { id: rows }
        onExited: code => root.take(code, rows.text)
    }
    Process {
        id: monitor
        // It sleeps until NetworkManager sends a signal; setpriv ends it with the shell, also after a crash.
        command: ["setpriv", "--pdeathsig", "TERM", "gdbus", "monitor", "--system", "--dest", "org.freedesktop.NetworkManager"]
        property int tries: 0
        stdout: SplitParser { onRead: line => { monitor.tries = 0; root.hear(line); } }
        onExited: if (++tries < 5) retry.start()         // without gdbus or a system bus it gives up
    }
    Timer { id: retry; interval: 10000; onTriggered: { monitor.running = true; root.refresh(); } }
    Process { running: true; command: ["sh", "-c", "command -v nm-connection-editor"]; onExited: code => root.editor = code === 0 }

    // Every command is a process of its own; `then(code, output, errors)` hears how it went.
    function run(command, then) { job.createObject(root, { command: command, then: then }); }
    Component {
        id: job
        Process {
            id: one
            property var then
            running: true
            environment: root.plain
            stdout: StdioCollector { id: said }
            stderr: StdioCollector { id: complained }
            onExited: code => { one.then(code, said.text, complained.text); destroy(); }
        }
    }

    // ---------- adding and removing ----------
    property bool importing: false
    property var imported: null              // { uuid, commands, stays } or { error }: how the last import went, until its page closes
    function importFile(path) {
        if (importing) return;
        importing = true; imported = null;
        // Detached: a restart of the shell must not stop it between adding the connection and switching it off.
        run(["setsid", "-f", "-w", "sh", Quickshell.shellPath("utils/vpn-import.sh"), path], (code, out, err) => {
            const got = Logic.importResult(out);
            importing = false;
            imported = code === 0 && got.uuid !== "" ? got : { error: Logic.importError(err, got.taken) };
            refresh();
        });
    }
    property var keeps: ({})                 // uuid -> true: its key files stay when it is removed
    function look(uuid) {
        run(["nmcli", "-w", "5", "-t", "-f", "vpn.data", "connection", "show", "uuid", uuid], (code, out) => keeps = put(keeps, uuid, Logic.keepsFiles(out)));
    }
    function remove(uuid) {
        const name = nameOf(uuid);
        run(["nmcli", "-w", "20", "connection", "delete", "uuid", uuid], (code, out, err) => {
            if (code !== 0) Toasts.show("key", "VPN not removed", name + ": " + Logic.callError(err), "warning");
            else { errors = put(errors, uuid); if (imported?.uuid === uuid) imported = null; }
            refresh();
        });
    }
    function edit() { Quickshell.execDetached(["nm-connection-editor"]); }

    // qs -c wernixshell ipc call vpn toggle   (for a keybind)
    IpcHandler {
        target: "vpn"
        function toggle(): void { root.toggle(); }
        function on(): void { root.turnOn(); }                   // the last used one, if none is on
        function off(): void { root.turnOff(); }
        function list(): string { return Logic.listing(root.list); }
        // One of them, by its UUID or its name. The answer is empty, or says why nothing happens.
        function connect(which: string): string { const v = Logic.find(root.list, which); if (v) root.connect(v.uuid); return v ? "" : "No VPN with exactly this UUID or name"; }
        function disconnect(which: string): string { const v = Logic.find(root.list, which); if (v) root.disconnect(v.uuid); return v ? "" : "No VPN with exactly this UUID or name"; }
    }
}
