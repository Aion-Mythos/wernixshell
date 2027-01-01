// Your phone through KDE Connect: which ones are paired and in reach, their battery and signal, and what you can do with
// them. The link itself is KDE Connect's own daemon. It is started only when it has a phone paired (its own list says so
// without starting it) and the mark in the bar or the battery warning is on, or when you open Settings > Phone. Without a
// paired phone nothing runs. While it is of use, one busctl sleeps until the daemon has something to say.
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
    property string picked: ""                             // the phone you chose, when there are several
    readonly property var current: Logic.chosen(phones, picked)
    readonly property bool inReach: phones.some(p => p.reachable)
    property var failures: ({})                            // device id -> why pairing did not work
    property string busy: ""                               // what is being done for you now: "ring", "send", ...
    signal pickFiles()                                     // Settings > Phone opens its file dialog
    property bool wantsFiles: false                        // the same, for when that page is not there yet

    function icon(type) { return Logic.icon(type); }
    function status(device) { return Logic.status(device); }
    function take(next) {
        state = next; asked = true;
        if (next.running) known = Logic.phones(next).length > 0;
        if (Settings.phone.lowBattery) for (const p of phones)
            if (Logic.warning(warned, p)) Toasts.show("battery_alert", p.name + ": battery low", p.charge + "% left. Plug it in.", "warning");
        if (phones.length === 0 && next.running && PopoutState.current === "phone") PopoutState.close();
    }
    property var warned: ({})

    // ---------- listening ----------
    onWatchingChanged: {
        bus.tries = 0; bus.running = watching;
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
        if (h.failed) { const f = Object.assign({}, failures); f[h.failed.id] = h.failed.why || "It did not work"; failures = f; }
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
    property var after: null                               // done once the answer is in
    function refresh(start) { if (start) mayStart = true; again.interval = Date.now() - reader.ended < 1500 ? 1500 : 250; if (!again.running) again.start(); }
    Timer { id: again; onTriggered: if (reader.running) again.start(); else { reader.start = root.mayStart; root.mayStart = false; reader.running = true; } }
    Process {
        id: reader
        property bool start: false
        property real ended: 0
        command: ["timeout", "60", "sh", Quickshell.shellPath("utils/phone.sh"), "read", start ? "yes" : "no"]
        stdout: StdioCollector { id: answer }
        onExited: {
            ended = Date.now();
            root.take(Logic.read(answer.text));
            const then = root.after; root.after = null;
            if (then) then();
            if (!root.watching) root.state = Logic.nothing();       // it was only for this once, and would get old
        }
    }
    // Read at start and when it changes. Once the daemon has answered, its word counts and not this file.
    readonly property string config: Quickshell.env("XDG_CONFIG_HOME") || Paths.home + "/.config"
    FileView { id: trusted; path: root.config + "/kdeconnect/trusted_devices"; printErrors: false; watchChanges: true; onFileChanged: reload()
               onLoaded: if (!root.state.running) root.known = Logic.trusted(text()) }

    // ---------- doing ----------
    function run(what, args, done) {
        if (busy !== "") return;
        busy = what;
        job.createObject(root, { done: done ?? null, command: ["timeout", "60", "sh", Quickshell.shellPath("utils/phone.sh"), what, ...args] }).running = true;
    }
    Component {
        id: job
        Process {
            id: process
            property var done: null
            stdout: StdioCollector { id: said }
            stderr: StdioCollector { id: trouble }
            onExited: code => {
                root.busy = "";
                if (done) done(code === 0, code === 0 ? said.text.trim() : Logic.failure(trouble.text));
                process.destroy();
            }
        }
    }
    function tell(title, icon) { return (ok, why) => { if (!ok) Toasts.show(icon, title, why, "warning"); }; }

    function ring(p) { run("ring", [p.id], (ok, why) => ok ? Toasts.show("smartphone", p.name + " is ringing", "Unlock it to make it stop.") : tell("Could not ring " + p.name, "smartphone")(ok, why)); }
    function clipboard(p) { run("clipboard", [p.id], (ok, why) => ok ? Toasts.show("content_paste", "Clipboard sent", "To " + p.name) : tell("Could not send the clipboard", "content_paste")(ok, why)); }
    function browse(p) { run("browse", [p.id], tell("Could not open the files of " + p.name, "folder_off")); }
    // `paths` are full paths or file addresses. What is not a file is left out.
    function send(p, paths) {
        const files = paths.map(f => Logic.pathOf(String(f))).filter(f => f !== "" && Logic.fileUrl(f) !== "").slice(0, 100);
        if (!files.length) { Toasts.show("send", "Nothing to send", "Pick one or more files."); return; }
        run("send", [p.id].concat(...files.map(f => [f, Logic.fileUrl(f)])), (ok, said) => {
            if (!ok) { tell("Could not send to " + p.name, "send")(ok, said); return; }
            const left = paths.length - Number(said);
            Toasts.show("send", "Sending " + (said === "1" ? "a file" : said + " files") + " to " + p.name, left > 0 ? left + " could not be read." : "");
        });
    }
    function chooseFiles() { wantsFiles = true; PopoutState.openSettings("PhonePage"); pickFiles(); }

    // Pairing is always a click of yours, on the phone and here.
    function pair(d) {
        const f = Object.assign({}, failures); delete f[d.id]; failures = f;
        run("pair", [d.id], (ok, why) => { if (!ok) { tell("Could not pair with " + d.name, "link")(ok, why); } refresh(false); });
    }
    function reply(d, yes) { run(yes ? "accept" : "refuse", [d.id], (ok, why) => { tell("Could not answer " + d.name, "link")(ok, why); refresh(false); }); }
    function unpair(d) { run("unpair", [d.id], (ok, why) => { tell("Could not unpair " + d.name, "link")(ok, why); refresh(false); }); }
    function search() { run("search", [], (ok, why) => { tell("Could not search", "devices")(ok, why); refresh(true); }); }

    // Does something with the phone, from outside the panel. Says so when there is none in reach.
    function withPhone(plugin, act) {
        const go = () => {
            const p = current && current.reachable ? current : phones.find(x => x.reachable);
            if (!p) Toasts.show("smartphone", "No phone in reach", known ? "" : "Pair one in Settings, on the page Phone.");
            else if (!p.can[plugin]) Toasts.show("smartphone", p.name + " does not allow this", "Turn it on in KDE Connect on the phone.");
            else act(p);
        };
        if (watching && state.running) { go(); return; }
        after = go;
        refresh(known);
    }

    // qs -c wernixshell ipc call phone ring | send /path/to/file | clipboard
    IpcHandler {
        target: "phone"
        function ring(): void { root.withPhone("ring", p => root.ring(p)); }
        function send(file: string): void { root.withPhone("send", p => root.send(p, [file])); }
        function clipboard(): void { root.withPhone("clipboard", p => root.clipboard(p)); }
    }
}
