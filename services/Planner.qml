// Your tasks and one note, for the Today drawer and for Quick. Saved as plain JSON in
// ~/.local/state/wernixshell/planner.json. A task is an object with: id, text and done, and when you said a day ("call Ali
// tomorrow 5pm") also date, start, time and repeat (see utils/Agenda.js) and rang (it reminded you). A task with a time
// reminds you then; a repeating one moves to its next day when you tick it off.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "../utils/Agenda.js" as Agenda

Singleton {
    id: root
    property var tasks: []                   // in the order you added them
    property string note: ""
    property bool ready: false               // the file was read (or there is none yet), so saving cannot lose anything
    readonly property int open: tasks.filter(t => !t.done).length

    readonly property int today: Agenda.numOf(clock.date)
    // The next one due first, then the ones without a day in the order you added them, then the ones you ticked off.
    readonly property var sorted: tasks.map((t, i) => [t, i, t.done ? 1 : 0, Agenda.due(t)])
        .sort((a, b) => a[2] - b[2] || (a[3] === b[3] ? 0 : a[3] - b[3]) || a[1] - b[1]).map(x => x[0])

    // day: the day meant when the text names none (without it such a task has no day)
    function add(text, day) {
        if (!ready || text.trim() === "") return false;
        const t = Object.assign({ id: tasks.reduce((m, t) => Math.max(m, t.id), 0) + 1, done: false }, Agenda.task(text, new Date(), day));
        t.rang = Agenda.due(t) <= Date.now();
        tasks = [...tasks, t];
        save();
        return true;
    }
    function toggle(task) {
        if (!task.done) Sounds.play("done");
        tasks = tasks.map(t => t.id !== task.id ? t
            : t.repeat && !t.done ? Object.assign({}, t, { date: Agenda.following(t, today), rang: false }) : Object.assign({}, t, { done: !t.done }));
        save();
    }
    // When a task is due, in words: "Tomorrow, 17:00, every week". Empty without a day. shown: a day whose name is left out.
    function when(t, shown) {
        if (!t.date) return "";
        const repeat = { daily: "every day", weekdays: "every weekday", weekly: "every week", monthly: "every month", yearly: "every year" }[t.repeat];
        return [Agenda.num(t.date) !== shown && Agenda.dayName(Agenda.num(t.date), today), t.time && Qt.formatTime(new Date(Agenda.due(t)), Settings.timeFormat), repeat].filter(x => x).join(", ");
    }
    function whenTyped(text, day) { return when(Agenda.task(text, new Date(), day)); }
    function on(day) { return Agenda.tasksOn(sorted, day); }
    function late(t) { return !t.done && Agenda.due(t) < clock.date.getTime(); }

    // A reminder stays on the screen until you close it. Do Not Disturb hides notifications, so then a toast says it too.
    // One that came due while the computer was off or asleep still comes, at the next minute.
    function remind(title, text) {
        Quickshell.execDetached(["notify-send", "-a", "Today", "-t", "0", "-i", "x-office-calendar", "--", title, text]);
        if (Notifs.dnd) Toasts.show("schedule", title, text, "long");
    }
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        onDateChanged: {
            const now = Date.now(), ringing = root.tasks.filter(t => t.time && !t.done && !t.rang && Agenda.due(t) <= now);
            if (ringing.length === 0) return;
            root.tasks = root.tasks.map(t => ringing.includes(t) ? Object.assign({}, t, { rang: true }) : t);
            root.save();
            ringing.forEach(t => root.remind(t.text, root.when(t)));
        }
    }
    function remove(task) { tasks = tasks.filter(t => t.id !== task.id); save(); }
    function clearDone() { tasks = tasks.filter(t => !t.done); save(); }
    function setNote(text) { if (ready && text !== note) { note = text; later.restart(); } }

    function save() { later.stop(); if (ready) file.setText(JSON.stringify({ tasks, note }, null, 2) + "\n"); }
    Timer { id: later; interval: 500; onTriggered: root.save() }          // not on every key
    Component.onDestruction: if (later.running) save()

    FileView {
        id: file
        path: Paths.state + "/planner.json"
        printErrors: false
        blockWrites: true                    // so the last words are on disk when the shell quits
        onLoaded: {
            try {
                const saved = JSON.parse(text());
                root.tasks = saved.tasks ?? []; root.note = saved.note ?? "";
                root.ready = true;
            } catch (e) { console.warn("planner.json is not valid JSON; tasks and note are off until it is fixed or moved away:", e); }
        }
        onLoadFailed: error => root.ready = error === FileViewError.FileNotFound
    }

    // qs -c wernixshell ipc call planner add "Buy milk"
    IpcHandler {
        target: "planner"
        // The day can be part of the text: "Call Ali tomorrow 5pm"
        function add(text: string): void { root.add(text); }
        function toggle(): void { if (TodayState.open && TodayState.view === 0) TodayState.open = false; else TodayState.show(0); }
    }
}
