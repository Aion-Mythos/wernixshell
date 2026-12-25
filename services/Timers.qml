// Countdown timers and focus sessions: some minutes of work with notifications kept quiet, then a break. They end at a
// time of day, so they survive a shell restart and a sleeping laptop. Saved in ~/.local/state/wernixshell/timers.json.
// A timer is an object with: id, kind (timer, focus or break), label, total (seconds), endsAt (ms, 0 while paused),
// left (seconds, while paused) and done (it rang and waits for you to put it away).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "../utils/Timers.js" as Format
import "../utils/Capture.js" as Clock

Singleton {
    id: root
    property var list: []                    // the newest last
    property real now: Date.now()
    property bool ready: false               // the saved timers were read, so saving cannot lose them
    property bool quieted: false             // Do Not Disturb was switched on by the focus session, so it goes off with it
    property string day: ""                  // the day `sessions` counts
    property int sessions: 0                 // focus sessions finished on that day
    readonly property string today: Qt.formatDate(new Date(now), "yyyy-MM-dd")
    readonly property int sessionsToday: day === today ? sessions : 0
    readonly property var session: list.find(t => t.kind !== "timer" && !t.done) ?? null      // the focus session or its break
    readonly property bool focusing: session?.kind === "focus"
    // The one to show in the bar: one that rang, else the one that ends first, else a paused one.
    readonly property var next: list.find(t => t.done) ?? list.filter(t => t.endsAt > 0).sort((a, b) => a.endsAt - b.endsAt)[0] ?? list[0] ?? null

    function remaining(t) { return Format.remaining(t, now); }
    function time(t) { return Clock.duration(remaining(t)); }
    function name(t) { return t.label || (t.kind === "focus" ? "Focus" : t.kind === "break" ? "Break" : Format.length(t.total) + " timer"); }

    function add(kind, seconds, label) {
        now = Date.now();
        const id = list.reduce((m, t) => Math.max(m, t.id), 0) + 1;
        list = [...list, { id, kind, label: label ?? "", total: seconds, endsAt: now + seconds * 1000, left: 0, done: false }];
        save();
    }
    // "10m tea": false when it is not a length of time.
    function start(text) {
        const t = Format.parse(text);
        if (t) add("timer", t.seconds, t.label);
        return t !== null;
    }
    function toggle(timer) {                 // pause or go on
        now = Date.now();
        list = list.map(t => t.id !== timer.id || t.done ? t : t.endsAt > 0 ? Object.assign({}, t, { left: remaining(t), endsAt: 0 })
                                                                            : Object.assign({}, t, { left: 0, endsAt: now + t.left * 1000 }));
        save();
    }
    function remove(timer) {
        list = list.filter(t => t.id !== timer.id);
        if (timer.kind === "focus") quiet(false);
        save();
    }
    function startFocus() {
        list = list.filter(t => t.kind === "timer");
        add("focus", Settings.timers.focus * 60);
        quiet(true);
    }
    function toggleFocus() { if (session) remove(session); else startFocus(); }
    function quiet(on) {
        if (on && Settings.timers.quiet && !Notifs.dnd) { Notifs.dnd = true; quieted = true; }
        else if (!on && quieted) { Notifs.dnd = false; quieted = false; }
        save();
    }

    function ring(t) {
        if (t.kind === "focus") {
            sessions = sessionsToday + 1; day = today;
            list = list.filter(x => x.id !== t.id);
            quiet(false);
            if (now - t.endsAt > Settings.timers.rest * 60000) { save(); return; }        // it ended while the computer was off or asleep: too late for its break
            add("break", Settings.timers.rest * 60);
            Toasts.show("coffee", "Time for a break", Format.length(Settings.timers.rest * 60) + ". Focus sessions today: " + sessions, "long");
        } else {
            list = list.map(x => x.id === t.id ? Object.assign({}, x, { done: true, endsAt: 0 }) : x);
            Toasts.show(t.kind === "break" ? "target" : "alarm", t.kind === "break" ? "Break over" : name(t) + ": time is up", "", "long");
        }
        if (Settings.timers.sound) Sounds.play("timer", true);
        save();
    }
    Timer {
        interval: 250; repeat: true; triggeredOnStart: true
        running: root.list.some(t => t.endsAt > 0)
        onTriggered: {
            root.now = Date.now();
            root.list.filter(t => t.endsAt > 0 && t.endsAt <= root.now).forEach(t => root.ring(t));
        }
    }

    function save() { if (ready) file.setText(JSON.stringify({ list, day, sessions, quieted })); }
    FileView {
        id: file
        path: Paths.state + "/timers.json"
        printErrors: false
        onLoaded: {
            try {
                const saved = JSON.parse(text());
                root.list = saved.list; root.day = saved.day; root.sessions = saved.sessions;
                if (saved.quieted && root.focusing) { Notifs.dnd = true; root.quieted = true; }      // Do Not Disturb itself is not saved
            } catch (e) { console.warn("timers.json is not readable, starting without timers:", e); }
            root.ready = true;
        }
        onLoadFailed: root.ready = true
    }

    // qs -c wernixshell ipc call timers start "10m tea"
    IpcHandler {
        target: "timers"
        function start(text: string): string { return root.start(text) ? "" : "Not a length of time. Try: 10m tea"; }
        function focus(): void { root.toggleFocus(); }
        function clear(): void { root.list.forEach(t => root.remove(t)); }
    }
}
