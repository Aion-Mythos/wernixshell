.pragma library
// What the bar shows (modules/bar): the next thing of the day in words, and how many app icons fit on the workspaces.

const MINUTE = 60000, SOON = 180, NEAR = 10;             // look 3 hours ahead (and back, for late tasks); the last 10 minutes stand out

// "20 min", "2 h", "1 h 20 min".
function span(minutes) {
    const h = Math.floor(minutes / 60), m = minutes % 60;
    return [h && h + " h", (m || !h) && m + " min"].filter(x => x).join(" ");
}

// The one thing to show beside the clock, or null: { title, when, state, task }, where state is "near", "late" or "soon".
// Whatever starts within 10 minutes (or an event that began less than 10 minutes ago) goes first, then the task that
// became late last, then the first thing in the coming 3 hours. `tasks` and `events` are those of services/Planner and
// Calendars, `due` is due() of utils/Agenda.js.
function next(tasks, events, now, due) {
    const all = [...tasks.filter(t => t.time && !t.done).map(t => ({ title: t.text, at: due(t), task: true })),
                 ...events.filter(e => e.time && e.end >= now).map(e => ({ title: e.title, at: e.start, task: false }))]
        .map(x => Object.assign(x, { left: Math.round((x.at - now) / MINUTE) }))
        .filter(x => x.left <= SOON && x.left >= (x.task ? -SOON : -NEAR))
        .map(x => Object.assign(x, { state: x.task && x.left < 0 ? "late" : x.left <= NEAR ? "near" : "soon" }));
    const rank = { near: 0, late: 1, soon: 2 };
    const first = all.sort((a, b) => rank[a.state] - rank[b.state] || (a.state === "late" ? b.at - a.at : a.at - b.at))[0];
    if (!first) return null;
    return { title: first.title.replace(/\s+/g, " ").trim(), state: first.state, task: first.task,
             when: first.state === "late" ? span(-first.left) + " late" : first.left <= 0 ? "now" : "in " + span(first.left) };
}

// The length of a workspace in the bar: its icons, and the number of the one you are on.
function length(icons, active) { return icons > 0 ? icons * 18 + (active ? 28 : 8) : active ? 24 : 8; }

// How many app icons each workspace may show (3 at most) so that all of them fit in `room`. `apps` is the number of
// apps on each; 0 means dots only.
function iconsEach(apps, active, room, gap) {
    for (let most = 3; most > 0; most--)
        if (apps.reduce((sum, n, i) => sum + length(Math.min(n, most), i === active) + gap, 0) <= room) return most;
    return 0;
}
