.pragma library
// The day as a line (modules/dashboard/DayLine.qml) and as a list (DayList.qml). Times are minutes since midnight.

// "17:09" or "5:09 PM" in minutes, -1 for anything else.
function minutes(text) {
    const m = /^(\d{1,2}):(\d{2})(?:\s*([AP])M)?$/i.exec(String(text).trim());
    if (!m) return -1;
    const h = m[3] ? +m[1] % 12 + (/p/i.test(m[3]) ? 12 : 0) : +m[1];
    return h * 60 + +m[2];
}

// The hours the line covers: 7 to 23, wider when something (or now, -1 on another day) is outside them.
function hours(spans, now) {
    const all = now < 0 ? spans : [...spans, { from: now, to: now }];
    return { from: all.reduce((m, s) => Math.min(m, Math.floor(s.from / 60)), 7),
             to: Math.min(24, all.reduce((m, s) => Math.max(m, Math.floor(s.to / 60) + (s.to % 60 > 0 || s.to === s.from ? 1 : 0)), 23)) };
}

// Put things that overlap side by side. extents: [{ top, bottom }] in pixels, sorted by top. Gives { column, of } for each:
// `of` is how many columns its group needs, column is -1 when there are already `most` things next to it.
function columns(extents, most) {
    const out = [];
    let group = [], ends = [];               // the things that touch each other, and where each of their columns ends
    const close = () => group.forEach(p => p.of = ends.length);
    for (const e of extents) {
        if (ends.every(end => end <= e.top)) { close(); group = []; ends = []; }
        let column = ends.findIndex(end => end <= e.top);
        if (column < 0 && ends.length < most) column = ends.length;
        if (column >= 0) ends[column] = e.bottom;
        const place = { column, of: 1 };
        out.push(place); group.push(place);
    }
    close();
    return out;
}

// The rows of the list. Today: what is late, the day in order, then under "Later" the coming days and what has no day.
// Another day: only that day. The done ones are counted, and listed at the end when showDone is on.
// o: { today, end (of the shown day, ms), tasks (sorted), dayTasks, events (of the shown day), upcoming, due (task => ms), showDone }
function rows(o) {
    const task = t => ({ id: "t" + t.id, kind: "task", at: o.due(t), item: t }), event = e => ({ id: "e" + e.id, kind: "event", at: e.start, item: e });
    // Qt's sort may swap equal ones, so their place decides.
    const order = list => list.map((r, i) => [r, i]).sort((a, b) => (a[0].at === b[0].at ? 0 : a[0].at - b[0].at) || a[1] - b[1]).map(p => p[0]);
    const mine = o.today ? o.tasks.filter(t => !t.done && o.due(t) < o.end) : o.dayTasks.filter(t => !t.done);
    const out = order([...o.events.map(event), ...mine.map(task)]);
    if (o.today) {
        const later = order([...o.upcoming.filter(e => e.start >= o.end).map(event), ...o.tasks.filter(t => !t.done && o.due(t) >= o.end).map(task)]);
        if (later.length > 0) out.push({ id: "later", kind: "later" }, ...later);
    }
    const done = (o.today ? o.tasks : o.dayTasks).filter(t => t.done);
    if (done.length > 0) out.push({ id: "done", kind: "done", count: done.length }, ...(o.showDone ? done.map(task) : []));
    return out;
}
