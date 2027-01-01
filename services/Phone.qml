// Your phone through KDE Connect: which ones are paired and in reach, their battery and signal, and what you can do with
// them. The link itself is KDE Connect's own daemon. It is started only when it has a phone paired (its own list says so
// without starting it) and the mark in the bar or the battery warning is on, or when you open Settings > Phone. It then runs
// until you log out. While it is of use, one busctl sleeps until the daemon has something to say.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../utils/Phone.js" as Logic

Singleton {
    id: root
    readonly property bool ready: true
    property var state: Logic.nothing()                    // see read() in utils/Phone.js
    property bool asked: false                             // the first answer is in
    property bool known: false                             // a phone is paired
    property bool looking: false                           // Settings > Phone is open
    readonly property bool watching: looking || PopoutState.current === "phone" || (known && (Settings.phone.mark || Settings.phone.lowBattery))
    readonly property bool searching: reader.running
    readonly property var phones: Logic.phones(state)
    property string picked: ""                             // the phone you used last, or the only one; kept over a restart
    readonly property bool shown: PopoutState.current === "phone"      // then no other phone takes its place under the pointer
    readonly property var current: Logic.chosen(phones, picked, shown)
    onShownChanged: if (!shown && state.whole) picked = Logic.keep(picked, phones)
    onPickedChanged: if (picked !== last.text().trim()) last.setText(picked + "\n")
    FileView { id: last; path: Paths.state + "/phone"; blockLoading: true; printErrors: false }
    Component.onCompleted: { const id = last.text().trim(); if (Logic.isId(id)) picked = id; }
    readonly property bool inReach: phones.some(p => p.reachable)
    property var failures: ({})                            // device id -> why pairing did not work
    property var refused: ({})                             // device id -> when you refused or cancelled it here
    // Who asks to pair, and with which key. For a moment after it changes, or after an answer, the page moves: a click may
    // hit the wrong row, so it does not count.
    readonly property string asking: state.devices.filter(d => d.pairing === "asked").map(d => d.id + " " + d.key).join("\n")
    onAskingChanged: moving.restart()
    Timer { id: moving; interval: 600 }
    property var doing: null                               // what is being done for you now: { what, args, done }
    property var queue: []                                 // and what comes after it
    readonly property string busy: doing?.what ?? ""
    signal pickFiles()                                     // Settings > Phone opens its file dialog
    property bool wantsFiles: false                        // the same, for when that page is not there yet

    function icon(type) { return Logic.icon(type); }
    function status(device) { return Logic.status(device); }
    function take(next) {
        state = next; asked = true;
        if (next.running && (next.whole || phones.length > 0)) known = phones.length > 0;
        if (next.whole && !shown) picked = Logic.keep(picked, phones);
        if (Settings.phone.lowBattery) for (const p of phones)
            if (Logic.warning(warned, p)) Toasts.show("battery_alert", p.name + ": battery low", p.charge + "% left. Plug it in.", "warning");
        if (phones.length === 0 && next.whole && PopoutState.current === "phone") PopoutState.close();
    }
    property var warned: ({})

    // ---------- listening ----------
    onWatchingChanged: {
        bus.tries = 0; reader.missed = 0; bus.running = watching;
        if (watching) refresh(true);
        else { again.stop(); revive.stop(); state = Logic.nothing(); asked = false; failures = {}; }
    }
    Process {
        id: bus
        property int tries: 0
        command: ["setpriv", "--pdeathsig", "TERM", "busctl", "--user", "--json=short", "--match=type='signal',path_namespace='/modules/kdeconnect'",
                  "--match=type='signal',sender='org.freedesktop.DBus',member='NameOwnerChanged',arg0='org.kde.kdeconnect'", "monitor"]
        stdout: SplitParser { onRead: line => { bus.tries = 0; root.hear(line); } }
        onRunningChanged: if (!running && root.watching && ++tries < 5) retry.restart()
    }
    Timer { id: retry; interval: 10000; onTriggered: { bus.running = root.watching; if (root.watching) root.refresh(false); } }
    function hear(line) {
        const h = Logic.heard(state, line);
        if (h.failed) failures = Logic.pairFailed(failures, refused, h.failed, Date.now());
        if (h.state !== state) take(h.state);
        if (h.again) refresh(false);
        if (h.gone) { warned = {}; if (Date.now() - revived > 600000) revive.restart(); }
    }
    // The daemon stopped. It is started once more, but not again and again: it may be broken, or you stopped it.
    property real revived: 0
    Timer { id: revive; interval: 5000; onTriggered: { root.revived = Date.now(); if (root.watching && !root.state.running) root.refresh(true); } }

    // ---------- asking ----------
    // Everything is read in one go, a moment after the last change. Devices nearby can come and go all the time, so there
    // is a pause between two readings.
    property bool mayStart: false
    property var after: []                                 // done once the answer is in
    function refresh(start) { if (start) mayStart = true; again.interval = Date.now() - reader.ended < 1500 ? 1500 : 250; if (!again.running) again.start(); }
    Timer { id: again; onTriggered: if (reader.running) again.start(); else { reader.start = root.mayStart; root.mayStart = false; reader.running = true; } }
    Process {
        id: reader
        property bool start: false
        property real ended: 0
        property int missed: 0                             // how often in a row a device did not answer
        command: ["timeout", "60", "sh", Quickshell.shellPath("utils/phone.sh"), "read", start ? "yes" : "no"]
        stdout: StdioCollector { id: answer }
        onExited: {
            ended = Date.now();
            const next = Logic.read(answer.text, root.state);
            root.take(next);
            if (!next.running || next.whole) missed = 0;
            else if (root.watching && ++missed < 4) retry.restart();
            if (!next.running && again.running) return;             // it is being started: that answer counts
            const then = root.after; root.after = [];
            then.forEach(act => act());
            if (!root.watching) root.state = Logic.nothing();       // it was only for this once, and would get old
        }
    }
    // Read at start and when it changes. Once the daemon has answered, its word counts and not this file.
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || Paths.home + "/.config"
    FileView { id: trusted; path: root.config + "/kdeconnect/trusted_devices"; printErrors: false; watchChanges: true; onFileChanged: reload()
               onLoaded: if (!root.state.running) root.known = Logic.trusted(text()) }

    // ---------- doing ----------
    // One thing at a time, in order.
    function run(what, args, done) {
        const next = { what, args, done };
        if (doing === null) begin(next);
        else if (Logic.later(queue, doing, next)) queue = [...queue, next];
    }
    function begin(next) {
        doing = next;
        job.createObject(root, { done: next.done ?? null, command: ["timeout", "60", "sh", Quickshell.shellPath("utils/phone.sh"), next.what, ...next.args] }).running = true;
    }
    Component {
        id: job
        Process {
            id: process
            property var done: null
            stdout: StdioCollector { id: said }
            stderr: StdioCollector { id: trouble }
            onExited: code => {
                if (done) done(code === 0, code === 0 ? said.text.trim() : Logic.failure(trouble.text));
                const next = root.queue[0] ?? null;
                root.queue = root.queue.slice(1);
                if (next) root.begin(next); else root.doing = null;
                process.destroy();
            }
        }
    }
    function tell(title, icon) { return (ok, why) => { if (!ok) Toasts.show(icon, title, why, "warning"); }; }

    function ring(p) { picked = p.id; run("ring", [p.id], (ok, why) => ok ? Toasts.show("smartphone", p.name + " is ringing", "Unlock it to make it stop.") : tell("Could not ring " + p.name, "smartphone")(ok, why)); }
    function clipboard(p) { picked = p.id; run("clipboard", [p.id], (ok, why) => ok ? Toasts.show("content_paste", "Clipboard sent", "To " + p.name) : tell("Could not send the clipboard", "content_paste")(ok, why)); }
    function browse(p) { picked = p.id; run("browse", [p.id], tell("Could not open the files of " + p.name, "folder_off")); }
    // `paths` are full paths or file addresses. What is not a file is left out.
    function send(p, paths) {
        const files = paths.map(f => Logic.pathOf(String(f))).filter(f => f !== "" && Logic.fileUrl(f) !== "");
        if (!files.length) { Toasts.show("send", "Nothing to send", "Pick one or more files."); return; }
        picked = p.id;
        // A hundred at a time: there is an end to how long a command can be.
        for (let i = 0; i < files.length; i += 100) {
            const some = files.slice(i, i + 100), count = some.length + (i === 0 ? paths.length - files.length : 0);
            run("send", [p.id].concat(...some.map(f => [f, Logic.fileUrl(f)])), (ok, said) => {
                if (!ok) { tell("Could not send to " + p.name, "send")(ok, said); return; }
                const left = count - Number(said);
                Toasts.show("send", "Sending " + (said === "1" ? "a file" : said + " files") + " to " + p.name, left > 0 ? left + " could not be read." : "");
            });
        }
    }
    // Files chosen for a phone a while ago: only to that one.
    function sendTo(id, name, paths) {
        const p = phones.find(x => x.id === id);
        if (p?.reachable) send(p, paths);
        else Toasts.show("send", name + (p ? " is out of reach" : " is not paired any more"), "Nothing was sent.", "warning");
    }
    function chooseFiles() { wantsFiles = true; PopoutState.openSettings("PhonePage"); pickFiles(); }

    // Pairing is always a click of yours, on the phone and here.
    function pair(d) {
        if (moving.running) return;
        const f = Object.assign({}, failures); delete f[d.id]; failures = f;
        run("pair", [d.id], (ok, why) => { if (!ok) { tell("Could not pair with " + d.name, "link")(ok, why); } moving.restart(); refresh(false); });
    }
    function reply(d, yes) {
        if (moving.running) return;
        if (!yes) { const r = Object.assign({}, refused); r[d.id] = Date.now(); refused = r; }
        run(yes ? "accept" : "refuse", yes ? [d.id, d.key] : [d.id], (ok, why) => { tell("Could not answer " + d.name, "link")(ok, why); moving.restart(); refresh(false); });
    }
    function unpair(d) { if (!moving.running) run("unpair", [d.id], (ok, why) => { tell("Could not unpair " + d.name, "link")(ok, why); refresh(false); }); }
    function search() { run("search", [], (ok, why) => { tell("Could not search", "devices")(ok, why); refresh(true); }); }

    // Does something with the phone, from outside the panel. Says so when there is none in reach.
    function withPhone(plugin, act) {
        const go = () => {
            const p = current;
            if (known && !state.running) Toasts.show("smartphone", "KDE Connect " + (state.installed ? "does not run" : "is not installed"), "See Settings, on the page Phone.");
            else if (!p) Toasts.show("smartphone", "No phone in reach", known ? "" : "Pair one in Settings, on the page Phone.");
            else if (!p.reachable) Toasts.show("smartphone", p.name + " is out of reach", phones.length > 1 ? "Choose another in Settings, on the page Phone." : "");
            else if (!p.can[plugin]) Toasts.show("smartphone", p.name + " does not allow this", "Turn it on in KDE Connect on the phone.");
            else act(p);
        };
        if (watching && state.running && !after.length) { go(); return; }
        after = [...after, go];
        refresh(watching);                                  // with both switches off it is not started for this
    }

    // qs -c wernixshell ipc call phone ring | send /path/to/file | clipboard
    IpcHandler {
        target: "phone"
        function ring(): void { root.withPhone("ring", p => root.ring(p)); }
        function send(file: string): void { root.withPhone("send", p => root.send(p, [file])); }
        function clipboard(): void { root.withPhone("clipboard", p => root.clipboard(p)); }
    }
}
