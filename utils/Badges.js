.pragma library
// The number on an app's icon in the taskbar, dock and launcher: its unread notifications, or the count it reports itself.

// Loose spelling: "Google Chrome" is "google-chrome".
function plain(s) { return String(s ?? "").toLowerCase().replace(/[\s_-]+/g, ""); }
// The last part of an id like "org.mozilla.Thunderbird", unless that says nothing ("org.telegram.desktop").
function tail(id) { const t = plain(id.split(".").pop()); return ["desktop", "app", "client", "linux", "main", "gui"].includes(t) ? "" : t; }
// The apps ([{ id, name, startupClass, icon }]) by everything they are looked up by. Made once per list of apps: with a few
// hundred of them, comparing each notification with every one was slow enough to see.
function index(apps) {
    const by = { exact: new Set(), id: new Map(), startupClass: new Map(), name: new Map(), tail: new Map(), icon: new Map() };
    const add = (map, key, app) => { if (!key) return; if (!map.has(key)) map.set(key, []); map.get(key).push(app); };
    for (const a of apps) {
        by.exact.add(a.id);
        add(by.id, plain(a.id), a); add(by.startupClass, plain(a.startupClass), a); add(by.name, plain(a.name), a);
        add(by.tail, tail(a.id), a); add(by.icon, a.icon, a);
    }
    return by;
}
// The id of the one app under these keys, "" for none or several.
function only(map, keys, test) {
    const hits = new Set();
    for (const k of keys) for (const a of map.get(k) ?? []) if (!test || test(a)) hits.add(a.id);
    return hits.size === 1 ? [...hits][0] : "";
}

// The app a desktop-entry hint names, or "". It is an id, sometimes a file name, a path or the window class.
function byHint(hint, apps) {
    const id = hint.split("/").pop(), ids = [id, id.replace(/\.desktop$/, "")];
    const exact = ids.find(i => apps.exact.has(i));
    if (exact) return exact;
    const want = ids.map(plain).filter(w => w !== ""), end = tail(ids[1]), maker = s => plain(s.split(".")[1]);
    // The last part alone will do for "nautilus", but org.kde.Calendar is not org.gnome.Calendar.
    return only(apps.id, want) || only(apps.startupClass, want)
        || (end ? only(apps.tail, [end], a => !ids[1].includes(".") || !a.id.includes(".") || maker(a.id) === maker(ids[1])) : "");
}

// The id of the app that sent a notification, or "" when that is not certain. A hint that names nothing here still decides:
// the sender is then some other program, whatever it calls itself. `apps` is from index().
function appOf(note, apps) {
    if (note.desktopEntry) return byHint(note.desktopEntry, apps);
    const name = plain(note.appName);
    if (name === "") return "";
    for (const map of [apps.id, apps.startupClass, apps.name, apps.tail]) if (map.has(name)) return only(map, [name]);
    // Scripts borrow icons, so an icon counts only if the names begin with the same word ("Telegram Desktop", "Telegram").
    const first = s => s.trim().toLowerCase().split(/\s+/)[0];
    return note.appIcon ? only(apps.icon, [note.appIcon], a => first(a.name) === first(note.appName)) : "";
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
