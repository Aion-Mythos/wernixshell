// The backup file (Settings > About > Back up and restore): one readable JSON file with the shell's settings and your own
// themes. It is also meant for sharing, so a file is treated as something a stranger wrote: every value is checked against
// RULES, both on the way out and on the way in, and anything that is not in there is left alone.
.pragma library

var FORMAT = "wernixshell-backup";
var VERSION = 1;
var LIMIT = 2 * 1024 * 1024;      // characters; a real one is some tens of thousands
var MOST_THEMES = 100;

// What each setting in the file may be. Kinds: see `kinds` below; a list is [kind, lowest, highest].
// A new setting goes in here, or in KEPT if it is private or only means something on one computer (tests/backup.test.mjs asks).
var RULES = {
    theme: { name: "themeId", flavour: "word", themeVariant: "word", mode: "mode", modeSource: "word", darkFrom: "time", darkUntil: "time",
             variant: "scheme", contrast: ["number", -1, 1], accentOverride: "colour", favourites: "ids", hidden: "ids", showHidden: "bool", targets: "switches" },
    launcher: { enableDangerousActions: "bool", view: "word", favourites: "ids", hidden: "ids" },
    quick: { sources: "ids", engine: "engine", timing: "bool" },
    wallpaper: { visualiser: "bool", fill: "word", transition: "word", separate: "bool", perScreen: "bool", onlyFavourites: "bool", slideshow: "bool", slideshowMinutes: ["number", 1, 1440],
                 videoPaused: "bool", videoMuted: "bool", videoSpeed: ["number", 0.1, 4], videoPauseFullscreen: "bool", videoPauseBattery: "bool",
                 videoVolume: ["number", 0, 1], videoFill: "word", videoDim: ["number", 0, 0.7], videoPlaylist: "bool", videoPlaylistMinutes: ["number", 1, 1440] },
    notifications: { timeout: ["number", 0, 60] },
    timers: { focus: ["number", 1, 180], rest: ["number", 1, 60], quiet: "bool", sound: "bool" },
    work: { usage: "bool" },
    desktop: { clock: "bool", clockPosition: "word", clockStyle: "word", clockScale: ["number", 0.5, 2], clockColor: "word", clockFont: "font",
               player: "bool", playerPosition: "word", clockX: ["number", -1, 1], clockY: ["number", -1, 1], playerX: ["number", -1, 1], playerY: ["number", -1, 1] },
    lock: { enabled: "bool", clockStyle: "word", clockFont: "font", clockScale: ["number", 0.5, 1.6], clockColor: "word", clockPosition: "word",
            showSeconds: "bool", showDate: "bool", layout: "word", enterAnim: "word", unlockAnim: "word", bgSource: "word",
            bgBlur: ["number", 0, 1], bgDim: ["number", 0, 0.8], bgGrain: ["number", 0, 0.3], widgetMedia: "bool", widgetWeather: "bool", widgetBattery: "bool",
            widgetDate: "bool", widgetNotifs: "bool", notifPrivacy: "word", passwordStyle: "word", capsWarning: "bool", showProfile: "bool", greeting: "bool",
            monitors: "word", preset: "lookId", customPresets: "looks", mediaArtBackground: "bool", quickToggles: "bool",
            screensaver: "bool", screensaverMinutes: ["number", 1, 120] },
    idle: { screenOff: ["number", 0, 1440], suspend: ["number", 0, 1440], lock: ["number", 0, 1440] },
    appearance: { animations: "bool", animationSpeed: ["number", 0.25, 4], transparency: ["number", 0, 0.6], rounding: ["number", 0, 1.5], borderWidth: ["number", 0, 3] },
    fonts: { main: "font", clock: "font", mono: "font", icons: "iconFont", extras: "bool" },
    region: { clock: "word", dataUnits: "word" },
    nightLight: { mode: "word", on: "bool", from: "time", until: "time", temperature: ["number", 1000, 10000] },
    saver: { dim: "bool", refresh: "bool", keys: "bool" },
    sounds: { on: "bool", volume: ["number", 0, 1], theme: "word", devices: "bool", windows: "bool", shell: "bool", alerts: "bool" },
    capture: { sound: "bool", textLanguages: "textLanguages" },
    weather: { units: "word" },
    dashboard: { look: "word", background: "word", side: "word", lyrics: "bool", next: "bool", figures: "bool", waves: "bool", user: "bool" },
    shell: { layout: "word" },
    beginner: { taskbarSize: ["number", 32, 72], centred: "bool", pins: "idsOrNone" },
    dock: { on: "bool", show: "word", delay: ["number", 0, 2000], size: ["number", 24, 64], running: "bool", marks: "bool", previews: "bool", badges: "bool", pins: "idsOrNone" },
    phone: { mark: "bool", lowBattery: "bool" },
    snap: { drag: "bool" },
    bar: { height: ["number", 24, 64], style: "word", appIcons: "bool", topButton: "bool", corners: "bool", wallpaper: "bool", media: "bool", stats: "bool", title: "bool" }
};
// What stays on the computer: never written to a file, and never taken from one.
var KEPT = {
    theme: ["latitude", "longitude", "source", "locked"],                  // where you are; a wallpaper's path; a palette frozen from that wallpaper
    quick: ["terminal", "customEngine"],                                   // a command the shell runs; an address that gets everything you search for
    wallpaper: ["dir"], work: ["folders"],                                 // folders
    lock: ["bgImage", "displayName", "message", "fingerprint"],            // a picture's path; your name and words; needs a reader and a system file
    weather: ["mode", "city", "latitude", "longitude"],                    // where you are
    display: ["monitors"]                                                  // resolutions of your own screens
};
var NOT_IN_A_LOOK = ["enabled", "monitors", "preset", "customPresets"];     // lock settings that a saved look never holds

// ---------- checking one value: each returns what may be used, or undefined ----------
function has(o, k) { return Object.prototype.hasOwnProperty.call(o, k); }
function isObject(v) { return typeof v === "object" && v !== null && !Array.isArray(v); }
function matching(v, pattern) { return typeof v === "string" && pattern.test(v) && !(v in {}) ? v : undefined; }      // `in`: "constructor" and the like
function word(v) { return matching(v, /^[A-Za-z0-9][A-Za-z0-9 _+-]{0,63}$/); }
function slug(v) { return matching(v, /^[a-z0-9]+(-[a-z0-9]+)*$/); }
function lookId(v) { return matching(v, /^[a-z0-9][a-z0-9-]{0,63}$/); }        // older ones can end in a hyphen
function customId(v) { return typeof v === "string" && v.length < 100 && v.startsWith("custom:") && slug(v.slice(7)) !== undefined ? v : undefined; }
// Text that is only shown: no control characters, no markup, no tricks with the direction of writing.
function plain(v, fallback) {
    var t = typeof v === "string" ? v.replace(/[\u0000-\u001f\u007f-\u009f\u2028-\u202e\u2066-\u2069<>]/g, "").trim().slice(0, 60) : "";
    return t === "" ? fallback : t;
}
function unique(list) { return list.filter((x, i) => x !== undefined && list.indexOf(x) === i); }

var kinds = {
    bool: v => typeof v === "boolean" ? v : undefined,
    word: word,
    mode: v => v === "dark" || v === "light" ? v : undefined,
    time: v => matching(v, /^([01][0-9]|2[0-3]):[0-5][0-9]$/),
    colour: v => v === "" ? v : matching(v, /^#?[0-9A-Fa-f]{6}$/),
    font: v => matching(v, /^[^\s.\-\/\\<>"`$;:|*?{}\u0000-\u001f\u007f][^\/\\<>"`$;:|*?{}\u0000-\u001f\u007f]{0,99}$/),    // a name, in any script
    themeId: v => customId(v) ?? word(v),
    engine: v => v === "custom" ? undefined : word(v),                      // it means nothing without its address
    ids: v => Array.isArray(v) ? unique(v.slice(0, 300).map(x => matching(x, /^[^\/\\<>\u0000-\u001f]{1,200}$/))) : undefined,      // ids of apps, themes and sources: only ever compared
    textLanguages: v => Array.isArray(v) ? unique(v.slice(0, 200).map(x => matching(x, /^[A-Za-z][A-Za-z0-9_]{0,40}(\/[A-Za-z0-9_]{1,40})?$/))) : undefined,      // "eng", "script/Latin"
    idsOrNone: v => v === null ? null : kinds.ids(v),
    lookId: v => v === "" ? v : lookId(v),
    scheme: v => matching(v, /^scheme-[a-z]+(-[a-z]+)*$/),                 // goes to a program as an argument
    iconFont: v => matching(v, /^Material Symbols (Outlined|Rounded|Sharp)$/),      // any other font has words where the icons are
    switches: v => {
        if (!isObject(v)) return undefined;
        const out = {};
        for (const k of Object.keys(v).slice(0, 30)) if (word(k) && typeof v[k] === "boolean") out[k] = v[k];
        return out;
    },
    looks: v => Array.isArray(v) ? v.slice(0, 100).map(look).filter(x => x) : undefined
};
function usable(rule, v) {
    if (!Array.isArray(rule)) return kinds[rule](v);
    return typeof v === "number" && isFinite(v) ? Math.max(rule[1], Math.min(rule[2], v)) : undefined;
}
// A saved lock screen look. Applying one sets its values, so only what the lock pages save in one is let through.
function look(v) {
    if (!isObject(v) || lookId(v.id) === undefined || !isObject(v.values)) return null;
    const values = {};
    for (const k in RULES.lock) {
        const x = NOT_IN_A_LOOK.includes(k) || !has(v.values, k) ? undefined : usable(RULES.lock[k], v.values[k]);
        if (x !== undefined) values[k] = x;
    }
    return { id: v.id, name: plain(v.name, "Look"), values };
}
// One of your own themes: { id: "custom:<slug>", label, mode, colours: { role: "rrggbb" } }.
function theme(v) {
    if (!isObject(v) || customId(v.id) === undefined || !isObject(v.colours)) return null;
    const colours = {};
    for (const k of Object.keys(v.colours).slice(0, 200)) {
        const hex = String(v.colours[k]).replace(/^#/, "").toLowerCase();
        if (/^[A-Za-z][A-Za-z0-9_]{0,59}$/.test(k) && !(k in {}) && /^[0-9a-f]{6}$/.test(hex)) colours[k] = hex;
    }
    if (!Object.keys(colours).length) return null;
    return { id: v.id, label: plain(v.label, "Theme"), mode: v.mode === "light" ? "light" : "dark", colours };
}
// The usable part of `settings`, and how many values were there but could not be used.
function checked(settings) {
    const out = {};
    let ignored = 0;
    for (const g in RULES) {
        if (!has(settings, g) || !isObject(settings[g])) continue;
        for (const k in RULES[g]) {
            if (!has(settings[g], k) || settings[g][k] === undefined) continue;
            const v = usable(RULES[g][k], settings[g][k]);
            if (v === undefined) { ignored++; continue; }
            if (!out[g]) out[g] = {};
            out[g][k] = v;
        }
    }
    return { settings: out, ignored };
}

// ---------- making a file ----------
// `current` holds the settings in use (defaults included), `themes` your own themes.
function build(current, themes, shellVersion, date) {
    return { format: FORMAT, formatVersion: VERSION, shellVersion: shellVersion, date: date.toISOString(),
             settings: checked(current).settings, themes: themes.map(theme).filter(t => t) };
}
function suggestedName(date) {
    const two = n => String(n).padStart(2, "0");
    return "wernixshell-" + date.getFullYear() + "-" + two(date.getMonth() + 1) + "-" + two(date.getDate()) + ".json";
}

// ---------- reading one ----------
// { ok: true, file: { date, shellVersion, settings, themes, ignored } } or { ok: false, error }.
function parse(text) {
    const no = error => ({ ok: false, error });
    const damaged = "This file is damaged.";
    if (text.length > LIMIT) return no("This file is too big to be a backup.");
    let j;
    try { j = JSON.parse(text); } catch (e) { return no(damaged); }
    if (!isObject(j) || j.format !== FORMAT) return no("This is not a Wernix Shell backup.");
    if (!Number.isInteger(j.formatVersion) || j.formatVersion < 1) return no(damaged);
    if (j.formatVersion > VERSION) return no("This backup was made by a newer Wernix Shell. Update this one first.");
    if (!isObject(j.settings) || !Array.isArray(j.themes)) return no(damaged);
    const c = checked(j.settings);
    const themes = j.themes.slice(0, MOST_THEMES).map(theme);
    const good = themes.filter(t => t);
    if (!Object.keys(c.settings).length && !good.length) return no("There is nothing in this backup that this version can use.");
    return { ok: true, file: {
        date: typeof j.date === "string" && !isNaN(Date.parse(j.date)) ? new Date(j.date).toISOString() : "",
        shellVersion: matching(j.shellVersion, /^[0-9][0-9A-Za-z.+-]{0,19}$/) ?? "",
        settings: c.settings, themes: good, ignored: c.ignored + themes.length - good.length + Math.max(0, j.themes.length - MOST_THEMES) } };
}

// ---------- restoring ----------
function sameTheme(a, b) {
    const x = Object.keys(a.colours), hex = v => String(v).replace(/^#/, "").toLowerCase();
    return a.mode === b.mode && x.length === Object.keys(b.colours).length && x.every(k => has(b.colours, k) && hex(a.colours[k]) === hex(b.colours[k]));
}
// Which themes to add, and which of the file's are here already (map: id in the file -> id here). A theme of yours is never
// replaced: a different one with the same name comes in as "<name> (backup)".
function plan(themes, own) {
    const add = [], map = {};
    for (const t of themes) {
        const second = t.label + " (backup)";
        const same = own.filter(o => sameTheme(o, t));
        const here = same.find(o => o.id === t.id) ?? same.find(o => o.label === t.label || o.label === second);
        if (here) { if (!map[t.id]) map[t.id] = here.id; continue; }
        const taken = own.some(o => o.label === t.label);
        add.push({ id: t.id, label: taken ? second : t.label, mode: t.mode, colours: t.colours });
    }
    return { add, map };
}
// Saved lock screen looks go the same way: yours stay, and the file's come in beside them. { list, map }
function mergeLooks(theirs, own) {
    const list = own.slice(), map = {};
    for (const t of theirs) {
        const second = t.name + " (backup)", values = JSON.stringify(t.values);
        const same = list.filter(m => { const l = look(m); return l && JSON.stringify(l.values) === values; });
        const here = same.find(m => m.id === t.id) ?? same.find(m => m.name === t.name || m.name === second);
        if (here) { map[t.id] = here.id; continue; }
        const base = t.id.replace(/-+$/, "");
        let id = t.id;
        for (let n = 2; list.some(m => m.id === id); n++) id = base + "-" + n;
        map[t.id] = id;
        list.push({ id, name: list.some(m => m.name === t.name) ? second : t.name, values: t.values });
    }
    return { list, map };
}
// The settings that will change: { group: { key: value } }. `map` gives the file's own themes their id here, `known` lists the
// built-in themes. A theme this shell does not have leaves the present one alone.
function changes(file, current, map, known) {
    const wanted = JSON.parse(JSON.stringify(file.settings)), t = wanted.theme;
    if (t && t.name !== undefined) {
        const own = t.name.startsWith("custom:"), k = known.find(x => x.id === t.name);
        if (own && map[t.name]) {
            const source = file.themes.find(x => x.id === t.name);
            Object.assign(t, { name: map[t.name], flavour: "custom" }, source ? { mode: source.mode } : {});
        } else if (t.name !== "dynamic" && !(k && k.flavours.some(f => f.id === t.flavour))) { delete t.name; delete t.flavour; delete t.mode; }
    } else if (t) { delete t.flavour; }
    for (const k of ["favourites", "hidden"])
        if (t && t[k]) t[k] = unique(t[k].map(id => id.startsWith("custom:") ? map[id] : id));
    const l = wanted.lock;
    if (l && l.customPresets) {
        const merged = mergeLooks(l.customPresets, current.lock.customPresets ?? []);
        l.customPresets = merged.list;
        if (l.preset && merged.map[l.preset]) l.preset = merged.map[l.preset];
    }
    const out = {};
    for (const g in wanted) for (const k in wanted[g]) {
        if (JSON.stringify(wanted[g][k]) === JSON.stringify(current[g] ? current[g][k] : undefined)) continue;
        if (!out[g]) out[g] = {};
        out[g][k] = wanted[g][k];
    }
    return out;
}
function count(set) { return Object.keys(set).reduce((n, g) => n + Object.keys(set[g]).length, 0); }

// Changes worth a sentence before you say yes: the ones that lower a guard or reach outside the shell.
function warnings(current, set) {
    const out = [], now = (g, k) => has(set, g) && has(set[g], k);
    const locks = now("lock", "enabled") ? set.lock.enabled : current.lock.enabled;
    if (current.lock.enabled && !locks) out.push("The lock screen is switched off.");
    if (locks && now("idle", "lock") && current.idle.lock > 0 && (set.idle.lock === 0 || set.idle.lock > current.idle.lock))
        out.push(set.idle.lock === 0 ? "The screen no longer locks by itself." : "The screen locks after " + set.idle.lock + " minutes instead of " + current.idle.lock + ".");
    if (now("idle", "suspend") && set.idle.suspend > 0 && !(current.idle.suspend > 0 && current.idle.suspend <= set.idle.suspend))
        out.push("The computer goes to sleep after " + set.idle.suspend + (set.idle.suspend === 1 ? " minute" : " minutes") + " without use.");
    if (now("lock", "notifPrivacy") && set.lock.notifPrivacy === "previews") out.push("The lock screen shows the app and title of your notifications.");
    if (now("work", "usage") && set.work.usage) out.push("The time you spend in each app is counted, on this computer only.");
    if (now("launcher", "enableDangerousActions") && set.launcher.enableDangerousActions) out.push("The launcher offers power actions, such as shutting down.");
    const names = { terminals: "terminals", gtk: "GTK apps", qt: "Qt apps", hyprland: "Hyprland" };
    const on = now("theme", "targets") ? Object.keys(set.theme.targets).filter(k => names[k] && set.theme.targets[k] && !(current.theme.targets || {})[k]) : [];
    if (on.length) out.push("The theme is also written into the settings of " + on.map(k => names[k]).join(", ") + ".");
    return out;
}

// ---------- undo ----------
// The backup that is made before a restore also holds { undo: { themes, before } }: the themes the restore added, and the
// settings it changed as they were, unchecked, because this file never leaves the computer. null: it was not set.
function undoable(text) {
    const r = parse(text);
    if (!r.ok) return null;
    const u = JSON.parse(text).undo, before = {};
    if (isObject(u) && isObject(u.before)) for (const g in RULES) {
        if (!has(u.before, g) || !isObject(u.before[g])) continue;
        for (const k in RULES[g]) if (has(u.before[g], k)) { if (!before[g]) before[g] = {}; before[g][k] = u.before[g][k]; }
    }
    return { file: r.file, before, themes: isObject(u) && Array.isArray(u.themes) ? u.themes.map(theme).filter(t => t) : [] };
}
