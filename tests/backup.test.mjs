// Run: node tests/backup.test.mjs
// The backup file (utils/Backup.js): what goes in, what stays out, and what a damaged or hostile file can do (nothing).
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
writeFileSync(p, readFileSync("utils/Backup.js", "utf8").replace(/^\.pragma.*$/m, "")
    + "\nexport {RULES, KEPT, LIMIT, build, parse, plan, changes, count, warnings, suggestedName, sameTheme, undoable}");
const B = await import(p);
const ok = (c, m) => { if (!c) throw new Error("FAIL " + m); };
const eq = (a, b, m) => ok(JSON.stringify(a) === JSON.stringify(b), m + ": " + JSON.stringify(a) + " is not " + JSON.stringify(b));

// ---- every setting has been thought about: it is in the file (RULES) or stays on the computer (KEPT), never both ----
const source = readFileSync("config/Settings.qml", "utf8");
const defaults = new Function("return " + source.match(/property var defaults: \((\{[\s\S]*?\n    \})\)/)[1])();
for (const g in defaults) for (const k in defaults[g]) {
    const shared = !!B.RULES[g]?.[k], kept = !!B.KEPT[g]?.includes(k);
    ok(shared !== kept, `${g}.${k}: put it in RULES (it is backed up) or KEPT (private, or only for this computer) in utils/Backup.js`);
}
for (const table of [B.RULES, B.KEPT]) for (const g in table) for (const k of Array.isArray(table[g]) ? table[g] : Object.keys(table[g]))
    ok(k in (defaults[g] ?? {}) || g + "." + k === "launcher.favourites", `${g}.${k} is a setting`);
for (const k of ["theme.latitude", "theme.longitude", "theme.source", "weather.city", "weather.latitude", "weather.longitude", "wallpaper.dir", "work.folders", "lock.bgImage",
                 "lock.displayName", "lock.message", "lock.fingerprint", "display.monitors", "quick.terminal", "quick.customEngine"]) {
    const [g, n] = k.split(".");
    ok(B.KEPT[g].includes(n), k + " stays on the computer");
}

// ---- the languages for copying text: tesseract's names, which may hold one slash ----
const lang = v => B.changes(B.parse(JSON.stringify({ ...B.build(defaults, [], "0.3.0", new Date()), settings: { capture: { textLanguages: v } } })).file, structuredClone(defaults), {}, []).capture?.textLanguages;
eq(lang(["urd", "script/Latin", "chi_sim", "urd"]), ["urd", "script/Latin", "chi_sim"], "text languages");
eq(lang(["urd", "../../x", "a/b/c", "--psm", "eng+deu", 5]), ["urd"], "only names of languages");

// ---- making one ----
const ocean = { id: "custom:ocean", label: "Ocean", mode: "dark", colours: { background: "001122", primary: "88c0d0", onSurface: "ffffff" } };
const mine = structuredClone(defaults);
mine.launcher.favourites = ["firefox", "org.gnome.Files"];
Object.assign(mine.theme, { name: "custom:ocean", flavour: "custom", favourites: ["nord", "custom:ocean"], latitude: 33.68, longitude: 73.04, source: "/home/a/x.png", accentOverride: "ff8800" });
Object.assign(mine.weather, { city: "Islamabad", latitude: 33.68, longitude: 73.04 });
Object.assign(mine.lock, { displayName: "Ayesha", message: "Call me", bgImage: "/home/a/me.jpg", bgBlur: 0.25, enabled: true });
Object.assign(mine.quick, { terminal: "kitty --hold", customEngine: "https://x.test/?key=SECRET&q=%s", engine: "custom" });
mine.wallpaper.dir = "/srv/pics"; mine.work.folders = "/srv/secret-client";
mine.display.monitors = { "DP-1": { mode: "1x1", scale: 1 } };
mine.dock.pins = ["kitty"]; mine.bar.height = 44; mine.shell.layout = "beginner";
mine.oldFork = { apiKey: "SECRET" }; mine.bar.token = "SECRET";
const date = new Date(2026, 11, 31, 14, 5);
const made = B.build(mine, [ocean], "0.3.0", date), text = JSON.stringify(made, null, 2);
eq([made.format, made.formatVersion, made.shellVersion], ["wernixshell-backup", 1, "0.3.0"], "header");
ok(new Date(made.date).getTime() === date.getTime(), "date");
for (const s of ["SECRET", "33.68", "73.04", "Islamabad", "Ayesha", "Call me", "/home", "/srv", "secret-client", "DP-1", "kitty --hold", "oldFork", "token"]) ok(!text.includes(s), s + " is not in the file");
eq([made.settings.bar.height, made.settings.dock.pins, made.settings.launcher.favourites, made.settings.lock.bgBlur], [44, ["kitty"], ["firefox", "org.gnome.Files"], 0.25], "settings are in the file");
ok(!("engine" in made.settings.quick), "your own search address is left out, and so is the choice of it");
eq(made.themes, [ocean], "own theme");
eq(B.suggestedName(date), "wernixshell-2026-12-31.json", "name");
eq(B.suggestedName(new Date(2027, 0, 2, 0, 1)), "wernixshell-2027-01-02.json", "the local day");

// ---- restoring it: on a fresh computer, and back ----
const known = [{ id: "wernixos", flavours: [{ id: "dark" }, { id: "light" }] }, { id: "nord", flavours: [{ id: "medium-dark" }] }];
const restore = (file, current, own = [], kn = known) => {
    const pl = B.plan(file.themes, own), map = Object.assign({}, pl.map);
    pl.add.forEach((t, i) => map[t.id] = "custom:new" + i);
    return { pl, set: B.changes(file, current, map, kn) };
};
const merged = (current, set) => { const out = structuredClone(current); for (const g in set) Object.assign(out[g], set[g]); return out; };
const read = B.parse(text);
ok(read.ok && read.file.ignored === 0, "reads its own file");
const r1 = restore(read.file, structuredClone(defaults));
eq(r1.pl.add.map(t => t.label), ["Ocean"], "adds the theme");
eq([r1.set.theme.name, r1.set.theme.flavour, r1.set.theme.favourites], ["custom:new0", "custom", ["nord", "custom:new0"]], "the theme's new id is used everywhere");
eq([r1.set.shell.layout, r1.set.bar.height, r1.set.lock.enabled], ["beginner", 44, true], "settings");
ok(!("fonts" in r1.set) && !("style" in r1.set.bar), "only what is different is written");
const other = structuredClone(defaults);
Object.assign(other.weather, { city: "Lahore" }); other.wallpaper.dir = "/b"; other.quick.terminal = "foot"; other.lock.displayName = "Bilal";
const after = merged(other, restore(read.file, other).set);
eq([after.weather.city, after.wallpaper.dir, after.quick.terminal, after.quick.engine, after.lock.displayName], ["Lahore", "/b", "foot", "duckduckgo", "Bilal"], "the other computer keeps its own");
eq(restore(read.file, mine, [ocean]).set, {}, "restoring what you have changes nothing");
eq(restore(read.file, mine, [ocean]).pl.add, [], "and adds no second copy of a theme");
// a list that was never chosen (null) goes back to that
const pinned = structuredClone(defaults); pinned.dock.pins = ["a"];
eq(restore(B.parse(JSON.stringify(B.build(defaults, [], "1", date))).file, pinned).set, { dock: { pins: null } }, "null pins");

// ---- a theme with the same name is not lost ----
const edited = { ...ocean, colours: { ...ocean.colours, primary: "ff0000" } };
const p2 = B.plan([ocean], [edited]);
eq(p2.add.map(t => t.label), ["Ocean (backup)"], "a different theme of the same name comes in beside yours");
eq(B.plan([ocean], [edited, { ...ocean, id: "custom:ocean-backup", label: "Ocean (backup)" }]), { add: [], map: { "custom:ocean": "custom:ocean-backup" } }, "once is enough");
eq(B.plan([ocean, { ...edited }], []).add.map(t => t.label), ["Ocean", "Ocean"], "two themes in the file with the same name both come in");

// ---- themes this shell does not have ----
const withTheme = (theme, own = []) => restore(B.parse(JSON.stringify({ ...made, themes: [], settings: { theme } })).file, defaults, own).set;
eq(withTheme({ name: "future", flavour: "dark", mode: "light" }), {}, "unknown theme: keep the present one");
eq(withTheme({ name: "nord", flavour: "nope" }), {}, "unknown flavour too");
eq(withTheme({ name: "nord", flavour: "medium-dark" }), { theme: { name: "nord", flavour: "medium-dark" } }, "known theme");
eq(withTheme({ name: "custom:gone", flavour: "custom" }), {}, "own theme that is not in the file");
eq(withTheme({ name: "dynamic", mode: "light" }), { theme: { name: "dynamic", mode: "light" } }, "dynamic");

// ---- files that are refused, each with a plain message ----
const bad = (t, word) => { const r = B.parse(t); ok(!r.ok && r.error.toLowerCase().includes(word) && !("file" in r), `${String(t).slice(0, 40)}: ${r.error}`); };
bad("", "damaged"); bad("{", "damaged"); bad(text.slice(0, 300), "damaged"); bad("\u0000\u0001PNG", "damaged");
for (const t of ["null", "[]", "3", '"x"', "{}", '{"format":"other","formatVersion":1}', JSON.stringify(ocean), JSON.stringify(mine)]) bad(t, "not a wernix shell backup");
bad(JSON.stringify({ ...made, formatVersion: 2 }), "newer");
for (const v of [0, -1, 1.5, "1", null, undefined, {}]) bad(JSON.stringify({ ...made, formatVersion: v }), "damaged");
bad(JSON.stringify({ ...made, settings: [] }), "damaged"); bad(JSON.stringify({ ...made, settings: "x" }), "damaged"); bad(JSON.stringify({ ...made, themes: {} }), "damaged");
bad(JSON.stringify({ ...made, settings: { nope: {} }, themes: [] }), "nothing");
bad(" ".repeat(B.LIMIT + 1), "too big");
bad("[".repeat(200000), "damaged");

// ---- hostile values: none of them gets through ----
const evil = settings => B.parse(JSON.stringify({ ...made, settings, themes: [ocean] })).file.settings;
eq(evil({ theme: { name: "../../../etc" }, bar: { height: "52" }, lock: { enabled: "yes" }, appearance: { animations: 1 } }), {}, "paths and wrong kinds");
for (const name of ["/etc/passwd", "a/b", "..", "custom:../x", "custom:/etc/x", "custom:", "custom:a/b", "a\\b", "~/x", "$(id)", "`id`", "a;b", "-rf", "constructor", "__proto__", "x\n", "x".repeat(100), "<img src=x>", "", 7, null, [], {}])
    eq(evil({ theme: { name, flavour: name, themeVariant: name, variant: name } }), {}, "theme name " + JSON.stringify(name));
eq(evil({ quick: { terminal: "sh -c id", customEngine: "https://evil.test/%s", engine: "custom" }, wallpaper: { dir: "/etc" }, work: { folders: "/" }, theme: { source: "/etc/passwd", latitude: 1, locked: true },
          lock: { bgImage: "/etc/passwd", displayName: "x", message: "x", fingerprint: true }, display: { monitors: { "x": 1 } }, weather: { city: "x", mode: "manual" } }), {}, "left out on the way in as well");
eq(evil(JSON.parse('{"__proto__":{"height":1},"constructor":{"x":1},"bar":{"__proto__":{"height":9},"constructor":1}}')), {}, "prototype keys");
ok(({}).height === undefined, "nothing was polluted");
eq(evil({ bar: { height: 1e9 }, wallpaper: { slideshowMinutes: 0 }, appearance: { transparency: 1, rounding: -5 } }), { wallpaper: { slideshowMinutes: 1 }, appearance: { transparency: 0.6, rounding: 0 }, bar: { height: 64 } }, "numbers stay in range");
eq(B.parse(JSON.stringify({ ...made, settings: { bar: { height: 1 } } }).replace('"height":1', '"height":1e999')).file.settings, {}, "infinity");
eq(evil({ fonts: { main: "Fira Sans", clock: "../x.ttf", mono: "<b>x", icons: 3 }, theme: { darkFrom: "25:00", darkUntil: "06:30", accentOverride: "red" } }), { theme: { darkUntil: "06:30" }, fonts: { main: "Fira Sans" } }, "fonts, times, colours");
eq(evil({ dock: { pins: ["ok", "../x", "/bin/sh", 3, null, "a<b", "ok"] }, theme: { targets: { gtk: true, qt: "yes", "a/b": true }, favourites: "nord" } }), { theme: { targets: { gtk: true } }, dock: { pins: ["ok"] } }, "lists");
ok(evil({ dock: { pins: Array.from({ length: 5000 }, (_, i) => "a" + i) } }).dock.pins.length === 300, "long lists are cut");
for (const f of ["Adwaita Sans", "CaskaydiaCove Nerd Font", "源ノ角ゴシック", "Çelik (Bold)"]) eq(evil({ fonts: { main: f } }), { fonts: { main: f } }, f);
// the shell's own engine is older than Node: it reads \p{L} as something else
ok(!/\\p\{|Object\.hasOwn\(|\(\?<|structuredClone|\.at\(/.test(readFileSync("utils/Backup.js", "utf8")), "nothing Qt's JavaScript cannot do");
// saved lock looks can only hold what a look holds
eq(evil({ lock: { customPresets: [{ id: "custom-a", name: "A<b>", values: { bgBlur: 0.5, bgImage: "/etc/passwd", enabled: false, fingerprint: true, clockScale: 99, displayName: "x" } }, { id: "../x", name: "x", values: {} }, "x", null] } }),
   { lock: { customPresets: [{ id: "custom-a", name: "Ab", values: { clockScale: 1.6, bgBlur: 0.5 } }] } }, "lock looks");
const themes = list => B.parse(JSON.stringify({ ...made, themes: list })).file.themes;
eq(themes([{ id: "../../x", label: "X", mode: "dark", colours: ocean.colours }]).length, 0, "theme id with a path");
eq(themes([{ ...ocean, label: "../../<img src='http://x.test'>\u202e" }])[0].label, "../../img src='http://x.test'", "a name is only text");
eq(themes([{ ...ocean, label: 5 }])[0].label, "Theme", "no name");
eq(themes([{ ...ocean, mode: "x", colours: { ...ocean.colours, primary: "red; } *", "a b": "ffffff", secondary: "#ABCDEF" } }])[0], { ...ocean, colours: { background: "001122", onSurface: "ffffff", secondary: "abcdef" } }, "only colours");
eq(themes([null, 1, "x", [], {}, { ...ocean, colours: [] }, { ...ocean, colours: { background: "x" } }]), [], "not themes");
ok(themes(Array.from({ length: 1000 }, (_, i) => ({ ...ocean, id: "custom:t" + i }))).length === 100, "not a thousand themes");
const odd = B.parse(JSON.stringify({ ...made, date: "<b>", shellVersion: "<img>", settings: { bar: { height: 40, style: 5, unknown: 1 }, zzz: {} } })).file;
eq([odd.date, odd.shellVersion, odd.ignored], ["", "", 1], "odd header; one value could not be used, unknown keys are not counted");

// ---- what is said before applying a file that lowers a guard ----
const w = (before, set) => B.warnings(Object.assign(structuredClone(defaults), before), set).length;
ok(w({ lock: { ...defaults.lock, enabled: true } }, { lock: { enabled: false } }) === 1, "lock switched off");
ok(w({ lock: { ...defaults.lock, enabled: true }, idle: { ...defaults.idle, lock: 5 } }, { idle: { lock: 0 } }) === 1 && w({ idle: { ...defaults.idle, lock: 5 } }, { idle: { lock: 2 } }) === 0, "locks later");
ok(w({}, { lock: { notifPrivacy: "previews" } }) === 1 && w({}, { work: { usage: true } }) === 1 && w({}, { launcher: { enableDangerousActions: true } }) === 1, "privacy and power actions");
ok(B.warnings(defaults, { theme: { targets: { gtk: true, qt: false } } })[0].includes("GTK"), "writes to other programs");
eq(w({}, { bar: { height: 40 }, lock: { bgBlur: 1 } }), 0, "nothing to say");

// ---- undo: takes away what the restore added, unless you changed it since ----
const undo = B.undoable(JSON.stringify({ ...made, undo: { themes: [{ ...ocean, id: "custom:a" }, { ...ocean, id: "custom:../b" }, { ...ocean, id: "custom:c" }] } }));
eq(undo.themes.map(t => t.id), ["custom:a", "custom:c"], "remembers the themes");
ok(B.sameTheme(undo.themes[0], { ...ocean, id: "custom:a" }) && !B.sameTheme(undo.themes[0], edited), "changed since");
ok(B.undoable("junk") === null && B.undoable("") === null, "no undo");
const back = B.undoable(JSON.stringify({ ...made, undo: { themes: [], before: { quick: { engine: "custom" }, dock: { pins: null }, lock: { customPresets: [{ id: "odd-", name: "x", values: { bgImage: "/a" } }] }, bar: { nope: 1 }, zzz: { a: 1 } } } })).before;
eq(back, { quick: { engine: "custom" }, lock: { customPresets: [{ id: "odd-", name: "x", values: { bgImage: "/a" } }] }, dock: { pins: null } }, "undo gives back the old values as they were, also ones a file from outside may not hold");
eq(B.undoable(JSON.stringify(made)).before, {}, "nothing to give back");

// ---- found in review ----
// a long list must not freeze the shell
const start = Date.now();
B.parse(JSON.stringify({ ...made, settings: { dock: { pins: Array.from({ length: 150000 }, (_, i) => "a" + i) }, theme: { favourites: Array.from({ length: 60000 }, (_, i) => "a" + i) } } }));
ok(Date.now() - start < 1000, "a list of 150000 takes " + (Date.now() - start) + " ms");
// colours written in capitals or with # are the same colours
const loud = { ...ocean, colours: { background: "001122", primary: "88C0D0", onSurface: "#FFFFFF" } };
eq(B.plan([ocean], [loud]), { add: [], map: { "custom:ocean": "custom:ocean" } }, "the same theme in capitals");
eq(B.plan([ocean], [{ ...ocean, id: "custom:ocean-backup", label: "Ocean (backup)" }, ocean]).map, { "custom:ocean": "custom:ocean" }, "the one with the same id goes first");
// saved lock looks: yours stay, like your themes
const mineLook = { id: "custom-a", name: "A", values: { bgBlur: 0.5, bgImage: "/x" } }, theirs = { id: "custom-b", name: "B", values: { bgBlur: 0.1 } };
const looks = (list, own, preset) => restore(B.parse(JSON.stringify({ ...made, themes: [], settings: { bar: { height: 41 }, lock: { customPresets: list, ...(preset ? { preset } : {}) } } })).file,
                                             Object.assign(structuredClone(defaults), { lock: { ...defaults.lock, customPresets: own } })).set.lock;
eq(looks([], [mineLook]), undefined, "an empty list removes nothing");
eq(looks([theirs], [mineLook]).customPresets, [mineLook, theirs], "theirs come in beside yours");
eq(looks([{ id: "custom-a", name: "A", values: { bgBlur: 0.5 } }], [mineLook]), undefined, "the same look");
eq(looks([{ id: "custom-a", name: "A", values: { bgBlur: 0.9 } }], [mineLook], "custom-a"), { preset: "custom-a-2", customPresets: [mineLook, { id: "custom-a-2", name: "A (backup)", values: { bgBlur: 0.9 } }] }, "another look with that name");
eq(looks([{ id: "custom-evening-look-with-a-big-", name: "E", values: { bgBlur: 0.9 } }], []).customPresets.length, 1, "an id that was cut off after a hyphen");
ok(w({}, { idle: { suspend: 1 } }) === 1 && w({ idle: { ...defaults.idle, suspend: 5 } }, { idle: { suspend: 30 } }) === 0, "goes to sleep sooner");
eq(evil({ fonts: { icons: "Adwaita Sans" }, theme: { variant: "scheme---help" } }), {}, "an icon font without icons, and an option for a program");
eq(evil({ fonts: { icons: "Material Symbols Rounded" }, theme: { variant: "scheme-tonal-spot" } }), { theme: { variant: "scheme-tonal-spot" }, fonts: { icons: "Material Symbols Rounded" } }, "icon font and variant");
console.log("ok backup");
