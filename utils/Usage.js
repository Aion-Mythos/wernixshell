.pragma library
// Time per app (services/Usage.qml): days is { "2026-12-25": { app: seconds } }.

// Adds seconds (or takes them back, never below 0) for an app on a day; keeps the newest 14 days.
function add(days, day, app, seconds) {
    const own = Object.assign({}, days[day]);
    own[app] = Math.max(0, (own[app] ?? 0) + seconds);
    const all = Object.assign({}, days, { [day]: own }), out = {};
    for (const d of Object.keys(all).sort().slice(-14)) out[d] = all[d];
    return out;
}
// A day as [{ app, seconds }], the most used first, without the ones under a minute.
function list(own) {
    return Object.keys(own ?? {}).map(app => ({ app, seconds: own[app] })).filter(a => a.seconds >= 60).sort((a, b) => b.seconds - a.seconds || (a.app < b.app ? -1 : 1));
}
function words(seconds) {
    const m = Math.floor(seconds / 60), h = Math.floor(m / 60);
    return h && m % 60 ? h + " h " + m % 60 + " min" : h ? h + " h" : m + " min";
}
