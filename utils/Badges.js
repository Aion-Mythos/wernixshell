.pragma library
// The number on an app's icon in the taskbar, dock and launcher: its unread notifications, or the count it reports itself.

// Loose spelling: "Google Chrome" is "google-chrome".
function plain(s) { return String(s ?? "").toLowerCase().replace(/[\s_-]+/g, ""); }
// The last part of an id like "org.mozilla.Thunderbird", unless that says nothing ("org.telegram.desktop").
function tail(id) { const t = plain(id.split(".").pop()); return ["desktop", "app", "client", "linux", "main", "gui"].includes(t) ? "" : t; }
function only(apps, test) { const hits = apps.filter(test); return hits.length === 1 ? hits[0].id : ""; }

// The app a desktop-entry hint names, or "". It is an id, sometimes a file name, a path or the window class.
function byHint(hint, apps) {
    const id = hint.split("/").pop(), ids = [id, id.replace(/\.desktop$/, "")];
    const exact = apps.find(a => ids.includes(a.id));
    if (exact) return exact.id;
    const want = ids.map(plain), end = tail(ids[1]);
    return only(apps, a => want.includes(plain(a.id))) || only(apps, a => a.startupClass && want.includes(plain(a.startupClass)))
        || (end ? only(apps, a => tail(a.id) === end) : "");
}

// The id of the app that sent a notification, or "" when that is not certain. A hint that names nothing here still decides:
// the sender is then some other program, whatever it calls itself. `apps` is [{ id, name, startupClass, icon }].
function appOf(note, apps) {
    if (note.desktopEntry) return byHint(note.desktopEntry, apps);
    const name = plain(note.appName);
    if (name === "") return "";
    const named = [a => plain(a.id) === name, a => plain(a.startupClass) === name, a => plain(a.name) === name, a => tail(a.id) === name];
    for (const test of named) {
        const hits = apps.filter(test);
        if (hits.length) return hits.length === 1 ? hits[0].id : "";
    }
    // Scripts borrow icons, so an icon counts only if the names begin with the same word ("Telegram Desktop", "Telegram").
    const first = s => s.trim().toLowerCase().split(/\s+/)[0];
    return note.appIcon ? only(apps, a => a.icon === note.appIcon && first(a.name) === first(note.appName)) : "";
}

// { id: count } for the unread notifications. An app that reports a count itself knows better: `said` is from heard().
function counts(notes, apps, said) {
    const out = {};
    for (const n of notes) { const id = appOf(n, apps); if (id) out[id] = (out[id] ?? 0) + 1; }
    for (const uri of Object.keys(said)) {
        const id = byHint(uri, apps), own = said[uri];
        if (!id || !own.used) continue;
        if (own.visible && own.count > 0) out[id] = own.count; else delete out[id];
    }
    return out;
}

// One line of `busctl --json=short monitor`, added to what the apps said before: { uri: { count, visible, used, sender } }.
// `used` is true once the app has shown a count; until then its silence means nothing (many only report progress).
// Gives back `said` itself when nothing changed. Any program can send anything, so nothing here is trusted.
function heard(said, line) {
    let m;
    try { m = JSON.parse(line); } catch (e) { return said; }
    const data = m?.payload?.data;
    if (!Array.isArray(data)) return said;
    if (m.member === "NameOwnerChanged") {
        const uris = Object.keys(said), left = {};
        for (const u of uris) if (said[u].sender !== data[0]) left[u] = said[u];
        return Object.keys(left).length === uris.length ? said : left;
    }
    const uri = data[0], props = data[1];
    if (m.member !== "Update" || typeof uri !== "string" || !uri.startsWith("application://") || !props) return said;
    const old = said[uri] ?? { count: 0, visible: false, used: false };
    const count = props.count?.data ?? old.count, visible = props["count-visible"]?.data ?? old.visible;
    if (!Number.isSafeInteger(count) || count < 0 || typeof visible !== "boolean") return said;
    if (count === old.count && visible === old.visible && m.sender === old.sender) return said;
    if (old.sender === undefined && Object.keys(said).length >= 100) return said;
    return Object.assign({}, said, { [uri]: { count, visible, used: old.used || (visible && count > 0), sender: m.sender } });
}

function label(count) { return count > 9 ? "9+" : count > 0 ? String(count) : ""; }
function spoken(name, count) { return count > 0 ? name + ", " + count + (count === 1 ? " notification" : " notifications") : name; }
