// A wallpaper for each screen, Settings > Wallpapers > A wallpaper for each screen (services/ScreenWallpapers.qml).
//
// Every screen that was ever plugged in has a place in a list: { name, id, now, light, dark, main, acting }.
//   name    "DP-1"; a dock may give the same screen another one next time
//   id      what the screen says about itself (maker, model, serial number), "" while that is unknown
//   now     its wallpaper; light, dark: its pair, see WallpaperPair.js
//   main    the main screen, the one path.txt is about: that of the Dynamic theme, the login screen and other programs
//   acting  the same one, or while that is not plugged in the one that stands in for it
// Functions return the very same list when they change nothing. Tested by tests/wallpaper-screens.test.mjs.
.pragma library

const MOST = 40;

function read(text) {
    let saved = null;
    try { saved = JSON.parse(text); } catch (e) { saved = null; }
    const string = v => typeof v === "string" ? v : "";
    const list = Array.isArray(saved) ? saved.filter(e => string(e?.name) !== "") : [];
    const one = key => list.findIndex(e => e[key] === true);
    return list.map((e, i) => ({ name: e.name, id: string(e.id), now: string(e.now), light: string(e.light), dark: string(e.dark),
                                 main: one("main") === i, acting: one("acting") === i }));
}

// The place of each screen ({ name, id, x, y }), -1 for a new one. A known id decides; the name does between two that are
// alike, and where one of the ids is unknown.
function places(list, screens) {
    const out = screens.map(() => -1);
    const pass = fits => screens.forEach((s, i) => { if (out[i] < 0) out[i] = list.findIndex((e, k) => !out.includes(k) && fits(e, s)); });
    pass((e, s) => e.name === s.name && e.id === s.id);
    pass((e, s) => e.id !== "" && e.id === s.id);
    pass((e, s) => e.name === s.name && (e.id === "" || s.id === ""));
    return out;
}

function acting(list) { return list.find(e => e.acting) ?? null; }

// One place with other values.
function change(list, at, values) {
    if (!list[at] || Object.keys(values).every(k => list[at][k] === values[k])) return list;
    return list.map((e, i) => i === at ? Object.assign({}, e, values) : e);
}
function only(list, at, key) { return list.reduce((l, e, i) => change(l, i, { [key]: i === at }), list); }
function setMain(list, at) { return only(list, at, "main"); }

// The list for the screens that are plugged in now. A new one starts with the `common` wallpaper ({ now, light, dark }). The
// first main screen is the one at the top left; it stays the main one until you choose another.
function arrange(list, screens, common) {
    if (screens.length === 0) return list;
    let at = places(list, screens);
    screens.forEach((s, i) => {
        if (at[i] >= 0) { list = change(list, at[i], { name: s.name, id: s.id !== "" ? s.id : list[at[i]].id }); return; }
        at[i] = list.length;
        list = list.concat({ name: s.name, id: s.id, now: common.now, light: common.light, dark: common.dark, main: false, acting: false });
    });
    const first = screens.reduce((best, s, i) => Math.abs(s.x) + Math.abs(s.y) < Math.abs(screens[best].x) + Math.abs(screens[best].y) ? i : best, 0);
    if (!list.some(e => e.main)) list = setMain(list, at[first]);
    const main = list.findIndex(e => e.main), before = list.findIndex(e => e.acting);
    list = only(list, at.includes(main) ? main : at.includes(before) ? before : at[first], "acting");
    const spare = list.filter((e, i) => !e.main && !at.includes(i)).slice(0, Math.max(0, list.length - MOST));
    return spare.length ? list.filter(e => !spare.includes(e)) : list;
}

// A wallpaper for one place. `mode` is "" without a pair; `later`: for the mode that is not in use.
function put(list, at, path, mode, later) {
    return change(list, at, Object.assign(later ? {} : { now: path }, mode === "" ? {} : { [mode]: path }));
}
// The acting main screen shows what path.txt and pair.json say.
function mirror(list, common) { return change(list, list.findIndex(e => e.acting), common); }

// The place that acts as the main screen since `next`, when another did in `list`; null when it is still the same one. That
// may have got another name or its description by now, but then nothing is left of the old place.
function handover(list, next) {
    const was = acting(list);
    return was && next.some(e => !e.acting && e.name === was.name && e.id === was.id) ? acting(next) : null;
}

// The mode changed: every other screen shows its wallpaper for it, or keeps the present one for it too.
function inMode(list, mode) {
    return list.reduce((l, e, i) => { const path = e[mode] !== "" ? e[mode] : e.now; return e.acting ? l : change(l, i, { now: path, [mode]: path }); }, list);
}
// A pair was switched on: what they show now is for this mode.
function keepMode(list, mode) { return list.reduce((l, e, i) => e.acting ? l : change(l, i, { [mode]: e.now }), list); }
