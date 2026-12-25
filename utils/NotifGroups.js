.pragma library
// The notification history sorted by app: the app with the newest message first, and only its newest message unless the
// app is in `opened`. Returns { list, count, first }: the records to show, and per app how many it has and the id of the
// record that carries its heading.
function group(history, opened) {
    const apps = [], byApp = new Map();
    for (const r of history) {
        if (!byApp.has(r.appName)) { byApp.set(r.appName, []); apps.push(r.appName); }
        byApp.get(r.appName).push(r);
    }
    const count = Object.create(null), first = Object.create(null);
    const list = [];
    for (const a of apps) {
        const own = byApp.get(a);
        count[a] = own.length; first[a] = own[0].id;
        list.push(...(opened.includes(a) ? own : own.slice(0, 1)));
    }
    return { list, count, first };
}

// How long a popup stays, in ms (0: until you close it). `asked` is the app's own time: ms, 0 for "keep it", negative for
// "you decide", which is `usual` seconds.
function timeout(asked, critical, usual) { return critical || asked === 0 ? 0 : asked > 0 ? asked : usual * 1000; }

// The popups to show: the first `most` of them, with the one whose id is `keep` always among them.
function shown(popups, most, keep) {
    const top = popups.slice(0, most), kept = popups.find(r => r.id === keep);
    if (kept && !top.includes(kept)) top[most - 1] = kept;
    return top;
}

// How long ago `time` was, both in ms: "now", "5 min", "3 h", then "Yesterday", "Mon" and "3 Dec".
function since(time, now) {
    const min = Math.floor((now - time) / 60000);
    if (min < 1) return "now";
    if (min < 60) return min + " min";
    if (min < 720) return Math.floor(min / 60) + " h";
    const midnight = new Date(now).setHours(0, 0, 0, 0), days = Math.ceil((midnight - time) / 86400000);
    if (days < 1) return Math.floor(min / 60) + " h";
    if (days === 1) return "Yesterday";
    const [weekday, month, day] = String(new Date(time)).split(" ");       // "Thu Dec 03 2026 ..."
    return days < 7 ? weekday : Number(day) + " " + month;
}
