// Run: node tests/utils.test.mjs  (strips the QML-only ".pragma library" line first)
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
const load = async (f, exp) => {
    const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
    writeFileSync(p, readFileSync(f, "utf8").replace(/^\.pragma.*$/m, "") + `\nexport {${exp}}`);
    return import(p);
};
const F = await load("utils/Fuzzy.js", "score"), C = await load("utils/Calc.js", "evaluate");
const ok = (c, m) => { if (!c) throw new Error("FAIL " + m); };
ok(F.score("ffx", "Firefox") > 0, "subsequence match");
ok(F.score("xyz", "Firefox") < 0, "no match");
ok(F.score("fire", "Firefox") > F.score("fx", "Firefox"), "consecutive ranks higher");
ok(C.evaluate("2+2*5") === "12", "precedence");
ok(C.evaluate("2^10") === "1024", "power");
ok(C.evaluate("hello") === null && C.evaluate("5") === null, "not a calculation");
ok(C.evaluate("process.exit()") === null && C.evaluate("(1+") === null, "rejects code and bad syntax");
console.log("ok");

const B = await load("utils/BarStyles.js", "list, current");
ok(B.list.length === 5 && B.list.every(s => B.current(s.value) === s.value), "the five bar styles");
ok(B.current("notch") === "blade" && B.current("islands") === "blocks" && B.current("line") === "slate" && B.current("nonsense") === "rail", "old bar styles move to a kept one");

const ST = await load("utils/Stats.js", "cores, busy, disks, mhz, push, memoryUsed, warn");
const c1 = ST.cores("cpu  9 9 9 9\ncpu0 10 0 10 80 0\ncpu1 0 0 0 100 0\nintr 5"), c2 = ST.cores("cpu0 60 0 10 130 0\ncpu1 0 0 0 200 0");
ok(c1.length === 2 && ST.busy(c1, c2).join() === "0.5,0" && ST.busy([], c2).join() === "0,0", "how busy each core was");
ok(ST.disks(" 259 0 nvme0n1 5 0 10 0 5 0 20 0\n 259 1 nvme0n1p1 5 0 10 0 5 0 20 0\n 253 0 dm-0 5 0 10 0 5 0 20 0").join() === "5120,10240", "disk bytes, partitions not counted twice");
ok(ST.mhz("cpu MHz\t\t: 1000.5\ncpu MHz : 2000.5") === 1501 && ST.mhz("") === 0, "average speed");
ok(ST.memoryUsed("MemTotal:  1000 kB\nMemFree: 1 kB\nMemAvailable:  100 kB") === 0.9 && ST.memoryUsed("") === 0, "memory in use");
const w = {}; ok([0.9, 0.96, 0.97, 0.93, 0.96, 0.8, 0.96].map(v => ST.warn(w, v, 0.95)).join() === "false,true,false,false,false,false,true", "one warning each time it fills up");
ok(ST.push({ a: [1, 2] }, { a: 3, b: 4 }, 2).a.join() === "2,3", "history keeps the newest");

const SY = await load("utils/Synth.js", "sounds, themes, render, wav, version, RATE");
for (const theme of Object.keys(SY.themes)) for (const name of Object.keys(SY.sounds)) {
    const r = SY.render(name, theme), peak = r.reduce((m, x) => Math.max(m, Math.abs(x)), 0);
    ok(r.every(isFinite) && Math.abs(peak - SY.sounds[name].level) < 0.02 && Math.abs(r[0]) < 0.01 && Math.abs(r[r.length - 1]) < 0.001 && r.length < 3.5 * SY.RATE, "the sound " + name + " (" + theme + ") is as loud as it says and starts and ends silent");
}
ok(new Set(Object.keys(SY.themes).map(SY.version)).size === 3, "every sound theme has its own files");
const wav = new DataView(SY.wav("tick", "soft"));
ok(wav.getUint32(0) === 0x52494646 && wav.getUint32(40, true) === wav.byteLength - 44 && wav.getUint32(24, true) === 44100, "WAV header");

const U = await load("utils/Udev.js", "event, drives");
const ev = o => U.event("UDEV  [1.0] add /devices/x (y)\n" + Object.entries(o).map(([k, v]) => k + "=" + v).join("\n"));
ok(ev({ ACTION: "add", SUBSYSTEM: "block", DEVTYPE: "disk", ID_BUS: "usb", ID_MODEL: "Ultra_Fit" }).name === "Ultra Fit" && ev({ ACTION: "remove", SUBSYSTEM: "block", DEVTYPE: "disk", ID_BUS: "usb" }).sound === "eject", "a USB drive in and out");
ok(ev({ ACTION: "add", SUBSYSTEM: "block", DEVTYPE: "partition", ID_BUS: "usb" }) === null && ev({ ACTION: "add", SUBSYSTEM: "usb", DEVTYPE: "usb_device", ID_USB_INTERFACES: ":080650:" }) === null
   && ev({ ACTION: "add", SUBSYSTEM: "usb", DEVTYPE: "usb_device", ID_USB_INTERFACES: ":090000:" }) === null && ev({ ACTION: "add", SUBSYSTEM: "block", DEVTYPE: "disk", ID_BUS: "ata" }) === null, "partitions, hubs and inner disks stay silent");
ok(ev({ ACTION: "add", SUBSYSTEM: "usb", DEVTYPE: "usb_device", ID_USB_INTERFACES: ":030101:", ID_MODEL: "Mouse" }).sound === "plug" && ev({ ACTION: "change", SUBSYSTEM: "block", DEVTYPE: "disk", DISK_MEDIA_CHANGE: "1", ID_FS_TYPE: "vfat" }).sound === "insert", "a mouse, and a card in a reader");
const lsblk = JSON.stringify({ blockdevices: [{ path: "/dev/sda", type: "disk", rm: true, hotplug: true, size: "14G", model: "Fit ", mountpoints: [null], children: [{ path: "/dev/sda1", label: "PHOTOS", mountpoints: ["/run/media/a/PHOTOS"] }] },
    { path: "/dev/sdb", type: "disk", rm: false, hotplug: true, size: "1T", mountpoints: [null], children: [{ path: "/dev/sdb1", mountpoints: ["/"] }] }, { path: "/dev/nvme0n1", type: "disk", rm: false, hotplug: false, size: "1T", mountpoints: [null] }] });
ok(U.drives(lsblk).length === 1 && U.drives(lsblk)[0].name === "PHOTOS" && U.drives(lsblk)[0].parts.join() === "/dev/sda1", "only drives that can go, never the system disk");
ok(U.drives("lsblk: not JSON").length === 0, "broken lsblk output is no drives, not a crash");
const stick = (...parts) => U.drives(JSON.stringify({ blockdevices: [{ path: "/dev/sda", type: "disk", rm: true, hotplug: true, size: "57.3G", mountpoints: [], children: parts }] }));
const big = stick({ path: "/dev/sda2", label: "EFI", size: "32M", fstype: "vfat", mountpoints: [] }, { path: "/dev/sda1", label: "Ventoy", size: "57.3G", fstype: "exfat", mountpoints: ["/run/media/a/Ventoy"], fsavail: "12G", "fsuse%": "79%" })[0];
ok(big.main === "/dev/sda1" && big.name === "Ventoy" && big.used === 0.79 && big.folder === "/run/media/a/Ventoy", "a drive opens its largest partition");
ok(stick({ path: "/dev/sda1", size: "57G", fstype: "crypto_LUKS", mountpoints: [], children: [{ path: "/dev/mapper/x", size: "57G", fstype: "ext4", mountpoints: ["/"] }] }).length === 0, "nor a system on an encrypted stick");

const K = await load("utils/Colours.js", "fromExts, mostVivid");
const t = K.fromExts({ on_surface_variant: "#aabbcc", primary: "#010203" });
ok(t.onSurfaceVariant === "aabbcc" && t.primary === "010203", "exts keys: camelCase, no #");
ok(K.mostVivid(["#17191f", "#4d2e1e", "#685859"]) === "#4d2e1e" && K.mostVivid(["#101010", "#202020"]) === "#101010", "most vivid source colour");
console.log("ok colours");

const Cat = await load("utils/Categories.js", "chipsFor, present");
ok(Cat.chipsFor(["Network", "WebBrowser"]).join() === "Internet", "categories merge into chips");
ok(Cat.chipsFor(["Unknown"]).join() === "Other" && Cat.chipsFor([]).join() === "Other", "unknown -> Other");
ok(Cat.present([{ categories: ["Game"] }, { categories: ["Development"] }]).join() === "Development,Games", "chips in fixed order");

const LR = await load("utils/LaunchRank.js", "home, rank, move");
const la = ["Zed", "Ark", "Mail", "Files", "Never"].map(name => ({ id: name.toLowerCase(), name }));
const homeIds = counts => LR.home(la, ["mail", "gone"], counts, 4).map(a => a.id).join();
ok(homeIds({ zed: 9, ark: 2, files: 3 }) === "mail,zed,ark,files", "home: favourites, then most used; never opened apps stay out");
ok(homeIds({ zed: 9, ark: 2, files: 3 }) === homeIds({ zed: 15, ark: 3, files: 2 }), "home: small changes in use move nothing");
ok(LR.home(la, ["mail"], { zed: 1 }, 1).length === 1, "home: limit");
const lr = (name, o) => ({ key: name, name, ...o });
const names = (q, rows) => LR.rank(q, rows, F.score).map(r => r.name).join();
ok(names("fi", [lr("Profile", {}), lr("Firefox", {}), lr("Files", { count: 9 }), lr("Zed", {})]) === "Files,Firefox,Profile", "rank: start of name, then use; no match left out");
ok(names("web", [lr("Zed", {}), lr("Firefox", { extras: [["Web Browser", 120]] }), lr("Webcam", {})]) === "Webcam,Firefox", "rank: a name beats a description");
ok(names("git", [lr("Antigravity", { count: 50 }), lr("GitHub pull requests", { window: true }), lr("Gitk", {})]) === "Gitk,GitHub pull requests,Antigravity", "rank: a window title beats letters in order");
const parts = [{ n: 8, cols: 6 }, { n: 3, cols: 2 }];
ok(LR.move(parts, 1, 0, 1) === 7 && LR.move(parts, 5, 0, 1) === 7, "move: down into a short row");
ok(LR.move(parts, 7, 0, 1) === 8 && LR.move(parts, 8, 0, -1) === 6 && LR.move(parts, 10, 0, 1) === 10, "move: between the two grids, stops at the end");
ok(LR.move(parts, 0, 0, -1) === 0 && LR.move(parts, 0, -1, 0) === 0 && LR.move([], 0, 1, 0) === 0, "move: edges");
ok(LR.move([{ n: 2, cols: 1 }, { n: 6, cols: 4 }], 1, 0, 1) === 2 && LR.move([{ n: 2, cols: 1 }, { n: 6, cols: 4 }], 5, 0, -1) === 1 && LR.move([{ n: 2, cols: 1 }, { n: 6, cols: 4 }], 3, 0, 1) === 7, "move: a list of windows over a grid of apps");
console.log("ok launcher utils");

const SS = await load("utils/SettingsSearch.js", "search");
const entries = [
    { id: "a", title: "Wallpaper folder", description: "Images in this folder", keywords: "pictures directory", pageName: "Appearance" },
    { id: "b", title: "Do Not Disturb", description: "Hide popups", keywords: "dnd quiet", pageName: "Notifications" },
    { id: "c", title: "Popup time", description: "How long a popup stays", keywords: "timeout", pageName: "Notifications" }
];
ok(SS.search(entries, "dnd").map(e => e.id).join() === "b", "keyword match");
ok(SS.search(entries, "popup")[0].id === "c", "title match ranks first");
ok(SS.search(entries, "notif popup").map(e => e.id).join() === "c,b", "every word must match (page name counts)");
ok(SS.search(entries, "zzz").length === 0 && SS.search(entries, "  ").length === 0, "no match / empty query");
console.log("ok settings search");

const Hex = await load("utils/Hex.js", "normalize, luminance, wantsDarkText, slug");
ok(Hex.normalize("#A1b2C3") === "a1b2c3" && Hex.normalize("abc") === "aabbcc" && Hex.normalize("xyz") === "" && Hex.normalize("#12345") === "", "hex normalising");
ok(Hex.wantsDarkText("ffffff") && !Hex.wantsDarkText("000000") && !Hex.wantsDarkText("1d4ed8"), "text colour on an accent");
ok(Hex.slug("My Theme!") === "my-theme" && Hex.slug("!!!") === "theme", "slug");

const Sun = await load("utils/Sun.js", "times, isNight, inWindow, nextChange, isOn");
const london = Sun.times(new Date(2026, 5, 21, 12), 51.5, -0.12);      // midsummer: a long day, sunrise early and sunset late
ok(london.sunset - london.sunrise > 15 * 3600000 && london.sunset - london.sunrise < 17 * 3600000, "London midsummer day is about 16 h");
const eq = Sun.times(new Date(2026, 2, 20, 12), 0, 0);                  // equinox on the equator: about 12 h
ok(Math.abs((eq.sunset - eq.sunrise) / 3600000 - 12) < 0.3, "equator equinox day is about 12 h");
ok(Sun.times(new Date(2026, 5, 21, 12), 80, 0) === null, "polar day has no sunrise");
ok(Sun.inWindow(new Date(2026, 0, 1, 23, 0), "19:00", "07:00") && !Sun.inWindow(new Date(2026, 0, 1, 12, 0), "19:00", "07:00") && Sun.inWindow(new Date(2026, 0, 1, 3, 0), "19:00", "07:00"), "dark window wraps midnight");
ok(!Sun.inWindow(new Date(), "bad", "07:00"), "bad time text is ignored");

// Night light: the schedule, and a switch by hand that lasts until the schedule's next change.
const jan = (d, h, m = 0) => new Date(2026, 0, d, h, m);
const byTime = { mode: "time", on: false, from: "20:00", until: "07:00", latitude: null, longitude: null };
ok(Sun.isOn(byTime, jan(1, 20), null) && Sun.isOn(byTime, jan(2, 3), null) && !Sun.isOn(byTime, jan(2, 7), null) && !Sun.isOn(byTime, jan(1, 19, 59), null), "night light: hours across midnight");
ok(Sun.isOn({ ...byTime, mode: "manual", on: true }, jan(1, 12), null) && !Sun.isOn({ ...byTime, mode: "manual" }, jan(1, 23), null), "night light: manual ignores the hours");
const off = { on: false, until: Sun.nextChange(byTime, jan(1, 23)) }, early = { on: true, until: Sun.nextChange(byTime, jan(1, 12, 30)) };
ok(off.until === jan(2, 7).getTime() && early.until === jan(1, 20).getTime(), "night light: next change, across midnight and the same day");
ok(!Sun.isOn(byTime, jan(2, 6, 59), off) && !Sun.isOn(byTime, jan(2, 7), off) && Sun.isOn(byTime, jan(2, 20), off), "night light: switched off by hand, back on the next evening");
ok(Sun.isOn(byTime, jan(1, 12, 30), early) && Sun.isOn(byTime, jan(1, 20), early) && !Sun.isOn(byTime, jan(2, 7), early), "night light: switched on early, still off in the morning");
ok(Sun.isOn(byTime, jan(2, 23), off), "night light: an old switch does not come back a day later");
const lon = -jan(10, 12).getTimezoneOffset() / 4;                       // a place that fits this machine's time zone
const bySun = { ...byTime, mode: "sunset", latitude: 51.5, longitude: lon }, sun = Sun.times(jan(10, 12), 51.5, lon);
const later = (t, min) => new Date(t.getTime() + min * 60000);
ok(!Sun.isOn(bySun, later(sun.sunset, -2), null) && Sun.isOn(bySun, later(sun.sunset, 2), null) && Sun.isOn(bySun, later(sun.sunrise, -2), null) && !Sun.isOn(bySun, later(sun.sunrise, 2), null), "night light: sunset to sunrise");
const dusk = Sun.nextChange(bySun, later(sun.sunrise, 60)) - sun.sunset;
ok(dusk >= 0 && dusk < 60000, "night light: a switch in the daytime ends at sunset");
ok(!Sun.isOn({ ...bySun, latitude: null }, jan(1, 23), null) && !Sun.isOn({ ...bySun, longitude: null }, jan(1, 23), null), "night light: off while the place is not known");
for (const from of ["", "bad", "20.00", "07:00"]) ok(!Sun.isOn({ ...byTime, from }, jan(1, 23), null), `night light: hours "${from}" to 07:00 never turn on`);
ok(Sun.nextChange({ ...byTime, from: "bad" }, jan(1, 23)) === jan(2, 23).getTime(), "night light: a switch by hand ends after a day when the schedule never changes");
console.log("ok night light");
console.log("ok theme utils");

const T = await load("utils/Templates.js", "kitty, ghostty, gtk, qt, hyprBorders");
const col = { primary: "a8c8ff", onPrimary: "05305f", background: "121317", onSurface: "e3e2e7", term1: "ff0000" };
ok(T.kitty(col).includes("color1 #ff0000") && T.kitty(col).includes("background #121317"), "kitty colours");
ok(T.ghostty(col).includes("palette = 1=#ff0000") && T.ghostty(col).includes("background = 121317"), "ghostty palette");
ok(T.gtk(col).includes("@define-color accent_bg_color #a8c8ff;") && T.gtk(col).includes("@define-color theme_bg_color_breeze"), "gtk named colours, adwaita and breeze");
ok(T.qt(col).includes("[Colors:Selection]") && T.qt(col).includes("BackgroundNormal=#a8c8ff"), "qt scheme");
ok(T.hyprBorders(col).active === "rgba(a8c8ffe6)", "hypr border");
ok([T.kitty(col), T.gtk(col), T.qt(col), T.ghostty(col)].every(t => t.includes("wernixshell-managed")), "marker in every file");
console.log("ok templates");

const W = await load("utils/Weather.js", "describe, temp");
ok(W.describe(0).icon === "sunny" && W.describe(63).text === "Rain" && W.describe(999).text === "Unknown", "weather codes");
ok(W.temp(20, "metric") === "20°" && W.temp(0, "imperial") === "32°", "temperature units");
console.log("ok weather");

const KB = await load("utils/Keybinds.js", "parse, title, caps");
const sample = '    ---- KEYBINDS ----\n    -- Window Actions\n    kbWindowFullscreen         = "SUPER + F",\n    kbNextWs = { "SUPER + mouse_down", "SUPER + Page_Down" },\n';
const parsed = KB.parse(sample);
ok(parsed.length === 2 && parsed[0].section === "Window Actions" && parsed[0].title === "Full screen", "keybind sections and titles");
ok(parsed[0].combos[0].join("+") === "Super+F" && parsed[1].combos.length === 2 && parsed[1].combos[1].join(" ") === "Super PgDn", "keybind combos");
console.log("ok keybinds");

const WC = await load("utils/WordClock.js", "phrase");
const at = (h, m) => new Date(2026, 0, 1, h, m);
ok(WC.phrase(at(11, 0), "en") === "eleven o'clock", "word clock: on the hour");
ok(WC.phrase(at(11, 20), "en") === "twenty past eleven", "word clock: past");
ok(WC.phrase(at(11, 30), "en") === "half past eleven", "word clock: half");
ok(WC.phrase(at(11, 40), "en") === "twenty to twelve", "word clock: to, next hour");
ok(WC.phrase(at(23, 58), "en") === "twelve o'clock", "word clock: rounds up across the hour and midnight");
ok(WC.phrase(at(13, 7), "en") === "five past one", "word clock: rounds to five");
ok(WC.phrase(at(11, 30), "ur") === "ساڑھے گیارہ بجے", "urdu: half past eleven");
ok(WC.phrase(at(1, 30), "ur") === "ڈیڑھ بجے" && WC.phrase(at(14, 30), "ur") === "ڈھائی بجے", "urdu: dedh and dhai");
ok(WC.phrase(at(11, 15), "ur") === "سوا گیارہ بجے" && WC.phrase(at(11, 45), "ur") === "پونے بارہ بجے", "urdu: sawa and paune");
ok(WC.phrase(at(11, 5), "ur") === "گیارہ بج کر پانچ منٹ", "urdu: minutes past");
ok(WC.phrase(at(11, 35), "ur") === "بارہ بجنے میں پچیس منٹ", "urdu: minutes to");
console.log("ok word clock");

const LP = await load("utils/LockPresets.js", "BUILTIN, capture, sanitise, parse, toJson, slug");
const cur = { clockStyle: "digital", clockScale: 1, showDate: true, bgBlur: 0.6, enabled: false };
ok(LP.BUILTIN.length === 5, "five built-in presets");
ok(LP.capture(cur).clockStyle === "digital" && LP.capture(cur).enabled === undefined, "capture keeps preset keys only");
const rt = LP.parse(LP.toJson("Mine", { clockStyle: "wordUr", clockScale: 1.2, enabled: true, bogus: 1 }), cur);
ok(rt.ok && rt.name === "Mine" && rt.values.clockStyle === "wordUr" && rt.values.clockScale === 1.2, "export then import");
ok(rt.values.enabled === undefined && rt.values.bogus === undefined, "import drops unknown and non-preset keys");
ok(LP.parse("{nope", cur).ok === false && LP.parse("{}", cur).ok === false, "import rejects junk");
ok(LP.sanitise({ clockStyle: 5, showDate: false }, cur).clockStyle === undefined, "import drops values of the wrong kind");
ok(LP.slug("My Calm Look!") === "my-calm-look" && LP.slug("Evening look with a big dial") === "evening-look-with-a-big", "slug");
console.log("ok lock presets");

// Settings search: every row with a settingId must have an entry in services/SettingsIndex.qml, ids must be unique and
// every entry must point at a real page file.
import { readdirSync as ls } from "node:fs";
const idx = readFileSync("services/SettingsIndex.qml", "utf8");
const rawIds = [...idx.matchAll(/\{\s*id:\s*"([^"]+)",\s*page\s*:\s*"(\w+)"/g)];
ok(new Set(rawIds.map(m => m[1])).size === rawIds.length, "settings index: ids are unique");
const pageFiles = new Set([...idx.matchAll(/\{ file: "(\w+)"/g)].map(m => m[1]));
ok(rawIds.every(m => pageFiles.has(m[2])), "settings index: every entry points at a page in `pages`");
ok([...pageFiles].every(f => ls("modules/settings/pages").includes(f + ".qml")), "settings index: every page file exists");
const used = [];
for (const f of ls("modules/settings/pages")) for (const m of readFileSync("modules/settings/pages/" + f, "utf8").matchAll(/settingId:\s*"([^"]+)"/g)) used.push(m[1]);
const known = new Set(rawIds.map(m => m[1]));
const missing = used.filter(id => !known.has(id));
ok(missing.length === 0, "settings index: rows without a search entry: " + missing.join(", "));
console.log("ok settings index");

// Quick: calculator, conversions, emoji, match helpers.
const QC = await load("utils/QuickCalc.js", "evaluate"), Cv = await load("utils/Convert.js", "convert");
ok(QC.evaluate("12*7") === "84" && QC.evaluate("20% of 150") === "30" && QC.evaluate("sqrt(16)") === "4", "quick calc: maths, percent of, functions");
ok(QC.evaluate("pi*2").startsWith("6.28318") && QC.evaluate("2^10") === "1024", "quick calc: constants and powers");
ok(QC.evaluate("e") === null && QC.evaluate("hello") === null && QC.evaluate("5") === null && QC.evaluate("process.exit()") === null && QC.evaluate("(1+") === null, "quick calc: not a calculation");
ok(QC.evaluate("1,000*2") === "2000" && QC.evaluate("1,234,567.5+1") === "1234568.5" && QC.evaluate("2,5*2") === "5" && QC.evaluate("0,125*8") === "1", "quick calc: thousands and decimal commas");
ok(Cv.convert("5 km in mi").text.startsWith("3.1068") && Cv.convert("70f to c").text.startsWith("21.11") && Cv.convert("1 lb in oz").text === "16 oz", "convert: length, temperature, mass");
ok(Cv.convert("5 km to kg") === null && Cv.convert("hello to world") === null && Cv.convert("10 m/s to km/h").text === "36 km/h", "convert: mismatched kinds, junk, speed");
const EM = await load("utils/Emoji.js", "search, popular");
ok(EM.search("fire")[0].char === "🔥" && EM.search("zzzzqq").length === 0 && EM.popular().length === 24, "emoji search");
const QM = await load("utils/QuickMatch.js", "ranges, markup, quality, took, size, asUrl, risky, tidy");
ok(JSON.stringify(QM.ranges("rep", "annual-report.pdf")) === "[[7,10]]" && JSON.stringify(QM.ranges("ffx", "Firefox")) === "[[0,1],[4,5],[6,7]]", "match ranges: substring, then letters in order");
ok(QM.markup("a<b>c", [[1, 2]], "red") === 'a<font color="red"><b>&lt;</b></font>b&gt;c', "markup escapes text");
ok(QM.quality("fire", "Firefox") === 2 && QM.quality("fox", "Firefox") === 0 && QM.quality("dev", "my-dev notes") === 1 && QM.quality("a", "a") === 3, "match quality classes");
ok(QM.took(850) === "0.9 ms" && QM.size(1234567) === "1.2 MB" && QM.tidy("/home/a/b", "/home/a") === "~/b", "formatting");
ok(QM.asUrl("example.com/x") === "https://example.com/x" && QM.asUrl("hello world") === "" && QM.risky("sudo pacman -Syu") && !QM.risky("ls -la"), "urls and risky commands");
console.log("ok quick utils");

// Quick ranking: relevance classes, the unified order, determinism.
const QR = await load("utils/QuickRank.js", "parseMode, nameRelevance, fileRelevance, rank");
const NR = QR.nameRelevance;
ok(NR("report", "report") === 1 && NR("report", "report.pdf") === 0.96 && NR("rep", "report.pdf") > 0.8 && NR("rep", "report.pdf") < 0.95, "relevance: exact, stem, prefix");
ok(NR("rep", "annual-report.pdf") >= 0.62 && NR("rep", "annual-report.pdf") < 0.8 && NR("port", "annual-report.pdf") < 0.6 && NR("port", "annual-report.pdf") >= 0.42, "relevance: word start beats substring");
ok(NR("ffx", "Firefox") > 0.1 && NR("ffx", "Firefox") <= 0.35 && NR("xyz", "Firefox") === 0 && NR("", "x") === 0, "relevance: letters in order are weak, no match is 0");
ok(NR("annual pdf", "annual-report.pdf") >= 0.4 && NR("annual pdf", "annual-report.pdf") < 0.5, "relevance: every word of the query");
ok(NR("rep", "report") > NR("rep", "reportxxxxxxxx") && NR("fire", "firefox") > NR("fire", "firefox-developer-edition"), "relevance: shorter text scores higher in a class");
ok(QR.fileRelevance("rep", "report.pdf", 134, 134) === NR("rep", "report.pdf") && QR.fileRelevance("rep", "report.pdf", 0, 134) === 0.8 * NR("rep", "report.pdf") && QR.fileRelevance("rep", "x.txt", 134, 134) === 0.25 && QR.fileRelevance("rep", "report", 1, 0) < QR.fileRelevance("rep", "report", 134, 134), "file relevance: the best-scored file is worth its name match, a low daemon score costs at most a fifth, a folder-only hit stays weak");
ok(JSON.stringify(QR.parseMode("> ls -la")) === '{"mode":"commands","text":"ls -la"}' && QR.parseMode("?cats").mode === "web" && QR.parseMode(":fire").text === "fire" && QR.parseMode("12*7").mode === "all", "prefix modes");
const item = (key, source, title, rel, more) => Object.assign({ key, source, title, rel }, more);
const mixed = [
    item("web", "web", "Search the web for rep", 0, { fallback: true }),
    item("s1", "settings", "Reports", 0.5),
    item("f1", "files", "report.pdf", 0.86),
    item("w1", "windows", "Report draft", 0.80),
    item("f2", "files", "x-report-y.txt", 0.45),
    item("c1", "clipboard", "reports and more", 0.45),
    item("calc", "calc", "84", 1, { first: true }),
    item("weak", "files", "r-e-p.txt", 0.05),
    item("hint", "files", "File search is off", 0, { hint: true })
];
const order = QR.rank(mixed).map(i => i.key);
ok(order[0] === "calc" && order[order.length - 1] === "web", "ranking: exact calculator first, web search last");
ok(order.indexOf("f1") < order.indexOf("w1") && order.indexOf("w1") < order.indexOf("s1"), "ranking: strong matches beat weak ones whatever the source");
ok(!order.includes("weak") && order.indexOf("hint") === order.length - 2, "ranking: too-weak matches dropped, the wernixd hint sits just above the web row");
ok(order.indexOf("f2") < order.indexOf("c1"), "ranking: equal relevance goes to the source bonus (files before clipboard)");
ok(JSON.stringify(QR.rank(mixed.slice().reverse()).map(i => i.key)) === JSON.stringify(order), "ranking: independent of the input order");
ok(QR.rank([item("b", "files", "bb", 0.6), item("a", "files", "aa", 0.6), item("c", "files", "c", 0.6)]).map(i => i.key).join("") === "cab", "ranking: ties go to the shorter, then the alphabetical title");
ok(QR.rank([item("w", "web", "Search", 0, { fallback: true }), ...Array.from({ length: 50 }, (_, i) => item("i" + i, "files", "n" + i, 0.9 - i / 100))], 5).length === 6, "ranking: the cap counts ranked rows, the web row always stays");
ok(QR.rank([item("calc", "calc", "4", 1, { first: true }), item("cmd", "commands", "ls", 1, { first: true })]).map(i => i.key).join() === "calc,cmd", "ranking: pinned rows keep the source order");
console.log("ok quick ranking");

// Themes: every native theme ships Deep (dark), Tinted (dark-tinted) and light, with the same keys; the tinted look is a secret,
// so it must not be in the Settings search; the setting defaults to "deep".
import { existsSync } from "node:fs";
const themeIndex = JSON.parse(readFileSync("data/themes/index.json", "utf8"));
const native = themeIndex.filter(t => (t.variants ?? []).includes("tinted"));
ok(native.length === 7, "themes: seven native themes have variants");
for (const t of native) {
    const files = ["dark", "dark-tinted", "light"].map(n => JSON.parse(readFileSync(`data/themes/${t.id}/${n}.json`, "utf8")));
    ok(files[1].mode === "dark" && files[1].flavour === "dark-tinted" && files[2].mode === "light", `themes: ${t.id} modes`);
    ok(JSON.stringify(Object.keys(files[0].colours)) === JSON.stringify(Object.keys(files[1].colours)), `themes: ${t.id} tinted has the same keys as dark`);
    ok(files[0].colours.background !== files[1].colours.background, `themes: ${t.id} tinted differs from deep`);
    const dark = t.flavours.find(f => f.id === "dark");
    ok(dark.swatch[0] === files[0].colours.background && dark.swatchTinted[0] === files[1].colours.background, `themes: ${t.id} index swatches match the files`);
}
ok(themeIndex.filter(t => !native.includes(t)).every(t => !existsSync(`data/themes/${t.id}/dark-tinted.json`)), "themes: community themes have no variants");
ok(!/themeVariant|tint/i.test(idx), "settings index: the tint sun is a secret, not searchable");
ok(/themeVariant: "deep"/.test(readFileSync("config/Settings.qml", "utf8")), "settings: themeVariant defaults to deep");
console.log("ok themes");

const M = await load("utils/Monitors.js", "currentMode, modeLabel, modes, scales, nearestScale, scalesFor, lua");
const mon = { name: "eDP-1", width: 1920, height: 1080, refreshRate: 60.052, transform: 0, availableModes: ["1920x1080@40.03Hz", "1920x1080@60.05Hz", "1280x720@60.00Hz"] };
ok(M.modes(mon).join() === "1920x1080@60.05Hz,1920x1080@40.03Hz,1280x720@60.00Hz", "modes: current one not listed twice, largest first");
ok(M.modeLabel("1280x720@60.00Hz") === "1280 × 720, 60 Hz", "mode label");
ok(M.scales(1920, 1080).every(s => Number.isInteger(+(1920 / s).toFixed(6)) && Number.isInteger(+(1080 / s).toFixed(6))), "scales give whole pixels");
ok([1, 1.25, 1.5, 2].every(s => M.scales(1920, 1080).includes(s)), "usual scales offered");
ok(M.scales(800, 480).includes(1), "100% on a small screen too");
ok(Math.abs(M.nearestScale(M.scales(1920, 1080), 1.3333334) - 4 / 3) < 1e-9, "rounded scale from hyprctl");
ok(M.lua(mon, "1920x1080@60.05Hz", 1.25) === 'hl.monitor({ output = "eDP-1", mode = "1920x1080@60.05", scale = 1.250000, transform = 0 })', "lua call");
ok(M.lua(mon, '1x1@1Hz" })os.exit()', 1) === "" && M.lua({ name: 'a"b' }, "1920x1080@60.05Hz", 1) === "", "refuses unexpected text");

// Lines copied from `gdbus monitor` and `gdbus call`. A signal for another session, or text that only looks like one, does nothing.
const L = await load("utils/Logind.js", "sessionPath, event");
const me = L.sessionPath("(objectpath '/org/freedesktop/login1/session/_32',)");
ok(me === "/org/freedesktop/login1/session/_32", "logind: own session path");
ok(L.sessionPath("(<false>,)") === "" && L.sessionPath("/org/freedesktop/login1: org.freedesktop.login1.Manager.SessionNew ('5', objectpath '/org/freedesktop/login1/session/_35')") === "", "logind: other lines are not our session");
const sleepLine = on => L.event(`/org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForSleep (${on},)`, me);
ok(sleepLine(true) === "sleep" && sleepLine(false) === "wake", "logind: sleep and wake");
ok(L.event("(<true>,)", me) === "sleep" && L.event("(<false>,)", me) === "wake", "logind: a sleep already under way");
ok(L.event("/org/freedesktop/login1/session/_32: org.freedesktop.login1.Session.Lock ()", me) === "lock", "logind: lock our session");
for (const line of [
    "/org/freedesktop/login1/session/_33: org.freedesktop.login1.Session.Lock ()",
    "/org/freedesktop/login1/session/_323: org.freedesktop.login1.Session.Lock ()",
    "/org/freedesktop/login1/session/_32: org.freedesktop.login1.Session.Unlock ()",
    "/org/freedesktop/login1: org.freedesktop.login1.Manager.PrepareForShutdown (true,)",
    "/org/freedesktop/login1: org.freedesktop.DBus.Properties.PropertiesChanged ('org.freedesktop.login1.Manager', {'DelayInhibited': <'shutdown:sleep'>, 'NCurrentInhibitors': <uint64 7>}, @as [])",
    "/org/freedesktop/login1/session/_32: org.freedesktop.DBus.Properties.PropertiesChanged ('org.freedesktop.login1.Session', {'Name': <'org.freedesktop.login1.Session.Lock ()'>}, @as [])",
    "Monitoring signals from all objects owned by org.freedesktop.login1",
    "The name org.freedesktop.login1 is owned by :1.6",
    "The name org.freedesktop.login1 does not have an owner", ""]) ok(L.event(line, me) === "", "logind: ignored: " + line);
ok(L.event("/org/freedesktop/login1/session/_32: org.freedesktop.login1.Session.Lock ()", "") === "", "logind: no lock before our session is known");
console.log("ok logind");

const Cap = await load("utils/Capture.js", "duration, fileName, selection, windowBoxes, fadeOut, colour");
ok([7, 59, 60, 754, 3600, 3723].map(Cap.duration).join() === "0:07,0:59,1:00,12:34,1:00:00,1:02:03", "capture: running time");
ok(Cap.fileName("Screenshot", new Date(2026, 0, 4, 2, 5, 3), "png") === "Screenshot 2026-01-04 02-05-03.png", "capture: file names have two digits everywhere, so they sort by date");
const area = Cap.selection("-1920,40 800x601\n");
ok(area.grim === "-1920,40 800x601" && area.recorder === "800x601+-1920+40", "capture: slurp's area for grim and the recorder, left of the first monitor too");
ok(["", "10,10 1x1", "10,10 300x2", "10,10 2x300", "selection cancelled", "1,2 30x40; ls"].every(s => Cap.selection(s) === null), "capture: a plain click or anything else is no area");

const screen = (o = {}) => ({ id: 0, x: 0, y: 0, width: 1920, height: 1080, scale: 1, transform: 0, activeWorkspace: { name: "1" }, specialWorkspace: { name: "" }, ...o });
const win = (x, y, w, h, o = {}) => ({ at: [x, y], size: [w, h], monitor: 0, mapped: true, hidden: false, fullscreen: 0, allowedOverFullscreen: false, ...o, workspace: { name: o.ws ?? "1" } });
const boxes = (clients, ...monitors) => Cap.windowBoxes(clients, monitors.length ? monitors : [screen()]);
ok(boxes([win(10, 20, 300, 400), win(400, 20, 300, 400, { ws: "2" }), win(0, 0, 9, 9, { mapped: false }), win(0, 0, 9, 9, { hidden: true })]) === "10,20 300x400", "capture: only windows on the workspace you see");
ok(boxes([win(10, 20, 300, 400), win(5, 5, 900, 900, { ws: "special:chat" })]) === "10,20 300x400", "capture: a closed special workspace is not offered");
ok(boxes([win(10, 20, 300, 400), win(1000, 20, 800, 400), win(5, 5, 900, 900, { ws: "special:chat" })], screen({ specialWorkspace: { name: "special:chat" } })) === "1000,20 800x400\n5,5 900x900", "capture: an open special workspace hides what is behind it");
ok(boxes([win(10, 20, 300, 400), win(50, 50, 80, 80, { allowedOverFullscreen: true }), win(0, 0, 1920, 1080, { fullscreen: 2 })]) === "50,50 80x80\n0,0 1920x1080", "capture: a fullscreen window hides the others");
ok(boxes([win(-100, 900, 300, 400), win(1920, 0, 300, 300)]) === "0,900 200x180", "capture: only the part on the monitor");
ok(boxes([win(1500, 0, 100, 100), win(1530, 0, 100, 100)], screen({ scale: 1.25 })) === "1500,0 36x100\n1530,0 6x100", "capture: a scaled monitor is smaller in slurp's coordinates");
ok(boxes([win(0, 1000, 100, 500)], screen({ transform: 1 })) === "0,1000 100x500", "capture: a turned monitor");
ok(boxes([win(2000, 5, 100, 100, { monitor: 1, ws: "3" }), win(1, 1, 10, 10)], screen(), screen({ id: 1, x: 1920, activeWorkspace: { name: "3" } })) === "1,1 10x10\n2000,5 100x100" && boxes([]) === "", "capture: every monitor, and none");

const anim = (...list) => JSON.stringify([list.map(([name, overridden, speed, enabled = true]) => ({ name, overridden, enabled, speed })), []]);
ok(Cap.fadeOut(anim(["global", true, 8], ["fade", true, 6], ["layers", false, 0], ["layersOut", true, 4], ["fadeLayers", true, 5], ["fadeLayersOut", false, 0])) === 500, "capture: how long a closed layer stays, inherited from the parent animation");
ok(Cap.fadeOut(anim(["global", true, 8, false])) === 0 && Cap.fadeOut(anim(["global", true, 80])) === 1000 && Cap.fadeOut("nonsense") === 500, "capture: animations off, very slow, unknown");
ok(Cap.colour("\u001b[1m#A1B2c3\u001b[0m\n") === "#a1b2c3" && Cap.colour("") === "" && Cap.colour("[ERR] #12 1234567") === "", "capture: the picked colour");
ok(/capture: \{ sound: false \}/.test(readFileSync("config/Settings.qml", "utf8")), "capture: sound is off by default");
console.log("ok capture");

const Tm = await load("utils/Timers.js", "parse, command, length, remaining");
const spoken = t => { const r = Tm.parse(t); return r && r.seconds + "|" + r.label; };
for (const [text, want] of [["10m tea", "600|tea"], ["1h30m", "5400|"], ["1h 30 min bread in oven", "5400|bread in oven"], ["90 s", "90|"], ["25", "1500|"], ["2 monitors", "120|monitors"],
    ["1,5 hours", "5400|"], ["5 Minutes Pasta", "300|Pasta"], ["24h", "86400|"]]) ok(spoken(text) === want, "timer: " + text + " gave " + spoken(text));
for (const text of ["", "tea", "0", "0m", "25h", "3d", "tea 10m", "10mm"]) ok(Tm.parse(text) === null, "timer: not a length: " + text);
ok([90, 5400, 1500, 0, 86400].map(Tm.length).join() === "1 min 30 s,1 h 30 min,25 min,0 s,24 h", "timer: length in words");
const run = { total: 60, endsAt: 100000, left: 0, done: false };
ok(Tm.remaining(run, 40000) === 60 && Tm.remaining(run, 99001) === 1 && Tm.remaining(run, 100000) === 0 && Tm.remaining(run, 1e9) === 0, "timer: counts down to 0 and stays there");
ok(Tm.remaining(run, 0) === 60, "timer: never more than its length when the clock was set back");
ok(Tm.remaining({ total: 60, endsAt: 0, left: 42, done: false }, 1e9) === 42 && Tm.remaining({ ...run, done: true }, 0) === 0, "timer: paused and finished");
ok(JSON.stringify(Tm.command("timer 10m tea")) === '{"timer":{"seconds":600,"label":"tea"}}' && Tm.command("Todo buy milk").task === "buy milk", "timers: typed in Quick");
ok(Tm.command("timer").hint && Tm.command("todo ").hint && Tm.command("todo.md") === null && Tm.command("timers") === null, "timers: half typed, and not meant for us");
console.log("ok timers");

const Ov = await load("utils/Overview.js", "workspaces, target, grid, place");
ok(Ov.workspaces([]).map(Ov.target).join() === "1,2,3,4,5", "overview: the five of the bar, also when empty");
ok(Ov.workspaces([{ id: 9, name: "9" }, { id: -98, name: "special:music" }, { id: 2, name: "2" }, { id: -1337, name: "web" }]).map(Ov.target).join() === "1,2,3,4,5,9,name:web,special:music", "overview: higher, named and special workspaces");
const five = Ov.grid(5, 1800, 900, 16 / 9, 20, 30);
ok(five.columns === 3 && five.w === 586 && five.h === 330, "overview: five cards in three columns, got " + JSON.stringify(five));
for (let n = 1; n < 25; n++) {
    const g = Ov.grid(n, 1200, 1800, 16 / 9, 20, 30), rows = Math.ceil(n / g.columns);
    ok(g.w > 0 && g.columns * g.w + (g.columns - 1) * 20 <= 1200 && rows * (g.h + 30) + (rows - 1) * 20 <= 1801 + rows, "overview: " + n + " cards fit");
}
const box = (c, m = {}) => { const p = Ov.place({ mapped: true, hidden: false, ...c }, { x: 0, y: 0, width: 1920, height: 1080, scale: 1, transform: 0, ...m }, 480, 270); return p && [p.x, p.y, p.w, p.h].join(); };
ok(box({ at: [960, 540], size: [960, 540] }) === "240,135,240,135", "overview: a quarter of the screen");
ok(box({ at: [1920, 0], size: [960, 540] }, { x: 1920, scale: 2 }) === "0,0,480,270", "overview: second monitor, scaled");
ok(box({ at: [0, 0], size: [1080, 1920] }, { transform: 1 }) === "0,0,151.875,270", "overview: a turned monitor");
ok(box({ at: [-900, 5000], size: [10, 10] }) === "0,252,24,18", "overview: a window off the screen can still be reached");
ok(box({ at: [0, 0], size: [9, 9], hidden: true }) === null && box({}) === null, "overview: hidden, or not known yet");
console.log("ok overview");

const Ng = await load("utils/NotifGroups.js", "group, timeout, shown, since");
const notes = [{ id: 5, appName: "Mail" }, { id: 4, appName: "Chat" }, { id: 3, appName: "Mail" }, { id: 2, appName: "constructor" }];
ok(Ng.group(notes, []).list.map(r => r.id).join() === "5,4,2" && Ng.group(notes, []).count.Mail === 2, "notifications: one per app");
ok(Ng.group(notes, ["Mail"]).list.map(r => r.id).join() === "5,3,4,2" && Ng.group(notes, ["Mail"]).first.Mail === 5, "notifications: an opened app");
ok(Ng.timeout(2000, false, 5) === 2000 && Ng.timeout(-1, false, 5) === 5000 && Ng.timeout(0, false, 5) === 0 && Ng.timeout(2000, true, 5) === 0, "notifications: the app's time is in ms");
ok(Ng.shown(notes, 2, -1).map(r => r.id).join() === "5,4" && Ng.shown(notes, 2, 2).map(r => r.id).join() === "5,2" && Ng.shown(notes, 9, 2).length === 4, "notifications: the newest popups, and the one you reply on");
const friNoon = new Date(2026, 11, 25, 12).getTime(), since = (...d) => Ng.since(new Date(2026, 11, ...d).getTime(), friNoon);
ok([since(25, 12, 1), since(25, 11, 55), since(25, 1), since(24, 23), since(24, 9), since(21, 9), since(3, 9)].join() === "now,5 min,11 h,Yesterday,Yesterday,Mon,3 Dec", "notifications: how long ago, got " + [since(25, 12, 1), since(25, 11, 55), since(25, 1), since(24, 23), since(24, 9), since(21, 9), since(3, 9)]);
console.log("ok notifications");

const Wk = await load("utils/Work.js", "folders, projects, matching, status, servers, programs");
ok(Wk.folders("code, ~/Projects/, /srv/git, code,", "/home/a").join() === "/home/a/code,/home/a/Projects,/srv/git", "work: folders");
const pr = Wk.projects("/h/b\tmain\t0\t0\n/h/a\tmain\t0\t2\n/h/z z\tdev\t12\t1\n");
ok(pr.map(p => p.name).join() === "a,z z,b" && pr.map(Wk.status).join("; ") === "2 to push; 12 changed, 1 to push; No changes", "work: projects");
ok(Wk.projects("/h/a\tmain\t0\t0\n/h/b\tmain\t0\t1\n").map(p => p.name).join() === "b,a", "work: something to push counts as work left");
ok(Wk.matching(pr, " Z ").map(p => p.name).join() === "z z" && Wk.matching(pr, "MAIN").length === 2 && Wk.matching(pr, "").length === 3 && Wk.matching(pr, "nope").length === 0, "work: filter by name or branch");
ok(JSON.stringify(Wk.servers('LISTEN 0 511 127.0.0.1:5173 0.0.0.0:* users:(("node",pid=1,fd=2))\nLISTEN 0 5 [::1]:631 [::]:*\nLISTEN 0 1 *:80 *:* users:(("caddy",pid=3,fd=1))')) === '[{"port":80,"name":"caddy"},{"port":5173,"name":"node"}]', "work: servers with a name");
const topText = "4\ntop - 1\n 1 a 20 0 1 1 1 S 99.0 9.0 0:01 old\n\ntop - 2\n 1 a 20 0 1 1 1 S 40.0 1.0 0:01 zen\n 2 a 20 0 1 1 1 S 40.0 2.0 0:01 zen\n 3 a 20 0 1 1 1 R 90.0 0.0 0:01 top\n 4 a 20 0 1 1 1 S 8.0 1.0 0:01 my app\n";
ok(Wk.programs(topText, 5).map(p => p.name + p.cpu.toFixed(2)).join() === "zen0.20,my app0.02", "work: programs, added up, of the whole computer");
const vitalText = topText + " 5 b 20 0 1 1 1 S 4.0 1.0 0:01 zen\n 6 a 20 0 1 1 1 S 3.0 1.0 0:01 Hyprland\n 7 lon+ 20 0 1 1 1 S 2.0 1.0 0:01 other\n";
ok(JSON.stringify(Wk.programs(vitalText, 9, "a").map(p => p.pids)) === "[[1,2],[4],[],[]]" && Wk.programs(vitalText, 9, "longname")[3].pids.join() === "7" && Wk.programs(topText, 1)[0].pids.length === 0, "work: only your own programs can be ended, and none the desktop runs on");
console.log("ok work");

const Ag = await load("utils/Agenda.js", "task, tasksOn, due, following, dayName, num, key, numOf, expand, ics");
const fri = new Date(2026, 11, 25, 12, 0), typed = s => { const t = Ag.task(s, fri); return [t.text, t.date, t.time, t.repeat].join("|"); };
ok(typed("call Ali tomorrow 5pm") === "call Ali|2026-12-26|17:00|", "agenda: day and time, got " + typed("call Ali tomorrow 5pm"));
ok(typed("buy milk") === "buy milk|||" && typed("buy sun cream") === "buy sun cream|||" && typed("read 10 pages") === "read 10 pages|||", "agenda: plain tasks stay as they are");
ok(typed("standup every weekday 9:30") === "standup|2026-12-28|09:30|weekdays" && typed("tomorrow") === "tomorrow|||", "agenda: repeats, and a day alone is a text");
const rent = Ag.task("rent 2027-01-31 every month", fri);
rent.date = Ag.following(rent, Ag.num("2027-01-31")); ok(rent.date === "2027-02-28", "agenda: a short month, got " + rent.date);
rent.date = Ag.following(rent, Ag.num("2027-02-28")); ok(rent.date === "2027-03-31", "agenda: and back to the 31st, got " + rent.date);
ok(Ag.following({ date: "2026-12-20", start: "2026-12-20", repeat: "daily" }, Ag.numOf(fri)) === "2026-12-25", "agenda: a late one moves to today, not the past");
ok(Ag.due({}) === Infinity && Ag.due({ date: "2026-12-25", time: "13:00" }) === new Date(2026, 11, 25, 13).getTime(), "agenda: due");
ok([-1, 0, 1, 3, 10].map(d => Ag.dayName(Ag.numOf(fri) + d, Ag.numOf(fri))).join() === "Yesterday,Today,Tomorrow,Monday,4 Jan 2027", "agenda: day names");
const cal = Ag.ics("BEGIN:VEVENT\nUID:1\nSUMMARY:Stand\\, up\nDTSTART:20261221T090000\nDTEND:20261221T091500\nRRULE:FREQ=WEEKLY;BYDAY=MO,FR\nEXDATE:20261228T090000\nEND:VEVENT", "work");
ok(Ag.expand(cal, Ag.numOf(fri), Ag.numOf(fri) + 8).map(e => e.title + e.day).join() === "Stand, up2026-12-25,Stand, up2027-01-01", "agenda: calendar file with a repeat and a day off");
console.log("ok agenda");

const Ly = await load("utils/Lyrics.js", "parse, plain, closest");
ok(JSON.stringify(Ly.parse("[ar: x]\n[01:02.50] Hello\n[01:05.00]")) === '[{"time":62.5,"text":"Hello"},{"time":65,"text":""}]' && Ly.parse(null).length === 0, "lyrics: lines and times");
ok(["Song - Remastered 2011", "Song (feat. A & B)", "Song [Official Video]", "Song (feat. A) - Live at B", "Song"].every(t => Ly.plain(t) === "Song"), "lyrics: plain title");
ok(["(Sittin' On) The Dock", "Twenty-One", "A - B", "Alive (Again)", "Live"].every(t => Ly.plain(t) === t), "lyrics: a title that is no extra stays whole");
ok(Ly.closest([{ duration: 200, syncedLyrics: null }, { duration: 205, syncedLyrics: "b" }, { duration: 201, syncedLyrics: "a" }], 200) === "a"
   && Ly.closest([{ duration: 240, syncedLyrics: "x" }], 200) === "", "lyrics: the closest in length");
const Us = await load("utils/Usage.js", "add, list, words");
let days = {}; for (let i = 1; i <= 20; i++) days = Us.add(days, "2026-12-" + String(i).padStart(2, "0"), "zen", 90);
ok(Object.keys(days).length === 14 && !days["2026-12-06"] && days["2026-12-20"].zen === 90, "app time: 14 days kept");
days = Us.add(Us.add(days, "2026-12-20", "zen", -200), "2026-12-20", "code", 3720);
ok(Us.list(days["2026-12-20"]).map(a => a.app + " " + Us.words(a.seconds)).join() === "code 1 h 2 min" && Us.list(undefined).length === 0, "app time: list");
console.log("ok app time");

// Keybinds: plain names, matching by words and keys, columns; clipboard entry kinds and facts
const KB2 = await load("utils/Keybinds.js", "title, matches, columns");
ok(KB2.title("kbMoveWinToWsSpecial") === "Move the window to the special workspace" && KB2.title("kbPrevWs") === "Previous workspace", "keybind names: plain English");
ok(KB2.title("kbMoveWinToWsNext") === "Move the window to the next workspace" && KB2.title("kbSpecialWs") === "Special workspace", "keybind names: next and special");
ok(KB2.title("kbWindowDecreaseWidth") === "Make the window narrower" && KB2.title("kbFooBar") === "Foo bar", "keybind names: unknown words stay");
const kbEntry = { section: "Window Actions", title: "Window fullscreen", combos: [["Super", "F"]] };
ok(KB2.matches(kbEntry, "super f") && KB2.matches(kbEntry, "full") && KB2.matches(kbEntry, "") && !KB2.matches(kbEntry, "super g"), "keybind search: words and keys");
const cols = KB2.columns([{ items: [1, 2, 3] }, { items: [1] }, { items: [1] }], 2);
ok(cols.length === 2 && cols[0].length === 1 && cols[1].length === 2, "keybind columns: shortest column gets the next group");
const CB = await load("utils/Clipboard.js", "kind, facts, oneLine");
ok(CB.kind("https://example.org/a") === "link" && CB.kind("#ff8800") === "colour" && CB.kind("hello") === "text" && CB.kind("x", true) === "picture", "clipboard kinds");
ok(CB.facts("abc\ndef") === "7 characters, 2 lines" && CB.facts("a") === "1 character" && CB.facts("12 KiB png 1920x1080", true) === "12 KiB png 1920x1080", "clipboard facts");
ok(CB.oneLine("a \n  b\t c ") === "a b c", "clipboard one line");
console.log("ok keybind names and clipboard helpers");

ok(Ag.task("buy milk", fri, Ag.num("2026-12-28")).date === "2026-12-28" && Ag.task("buy milk tomorrow", fri, Ag.num("2026-12-28")).date === "2026-12-26" && Ag.task("buy milk", fri, Ag.numOf(fri)).date === null, "agenda: a task typed on another day belongs to it");
const daily = { id: 1, date: "2026-12-25", start: "2026-12-21", repeat: "weekdays" };
ok([24, 25, 26, 28].map(d => Ag.tasksOn([daily, { id: 2 }], Ag.num("2026-12-" + d)).map(t => t.ahead ? "ahead" : "now").join()).join("|") === "|now||ahead", "agenda: a repeating task on later days");
const Dl = await load("utils/DayLine.js", "minutes, hours, columns, rows");
ok(["17:09", "5:09 PM", "12:05 AM", "12:00 PM", ""].map(Dl.minutes).join() === "1029,1029,5,720,-1", "day line: times in both formats");
const h = (s, n) => { const r = Dl.hours(s, n); return r.from + "-" + r.to; };
ok(h([], -1) === "7-23" && h([{ from: 390, to: 400 }], 1430) === "6-24" && h([{ from: 1380, to: 1380 }], -1) === "7-24" && h([{ from: 1200, to: 1440 }], 125) === "2-24", "day line: hours");
const colsOf = (list, most) => Dl.columns(list.map(e => ({ top: e[0], bottom: e[1] })), most).map(p => p.column + "/" + p.of).join();
ok(colsOf([[0, 50], [20, 60], [50, 90], [95, 120]], 3) === "0/2,1/2,0/2,0/1", "day line: things that overlap stand side by side");
ok(colsOf([[0, 50], [10, 40], [20, 30], [60, 70]], 2) === "0/2,1/2,-1/2,0/1" && colsOf([], 3) === "", "day line: one with no room, and an empty day");
const due = t => Ag.due(t), tk = (id, date, done) => ({ id, date, time: null, done: !!done }), at0 = d => new Date(2026, 11, d).getTime();
const rowsOf = more => Dl.rows(Object.assign({ today: true, end: at0(26), tasks: [tk(1, "2026-12-24"), tk(2, "2026-12-25"), tk(3, "2026-12-26"), tk(4, null), tk(5, null, true)], dayTasks: [], due,
    events: [{ id: "a", start: at0(25) + 36e5 }], upcoming: [{ id: "a", start: at0(25) + 36e5 }, { id: "b", start: at0(26) }], showDone: false }, more)).map(r => r.id).join();
ok(rowsOf({}) === "t1,ea,t2,later,eb,t3,t4,done", "day list: today, got " + rowsOf({}));
ok(rowsOf({ showDone: true }).endsWith("done,t5") && rowsOf({ today: false, events: [], dayTasks: [tk(3, "2026-12-26")] }) === "t3", "day list: done ones, and another day");
console.log("ok day line");

const Bar = await load("utils/Bar.js", "span, next, length, iconsEach");
const noon = new Date(2026, 11, 25, 12).getTime(), min = 60000;
const task = (text, time, more) => ({ text, date: "2026-12-25", time, done: false, ...more }), event = (title, from, to) => ({ title, time: "x", start: noon + from * min, end: noon + to * min });
const nextIs = (tasks, events) => { const n = Bar.next(tasks, events, noon, Ag.due); return n && [n.title, n.when, n.state].join("|"); };
ok([5, 60, 80, 120].map(Bar.span).join() === "5 min,1 h,1 h 20 min,2 h", "bar: spans");
ok(nextIs([], []) === null && nextIs([task("A", "15:01"), task("B", "08:00"), task("C", "12:20", { done: true }), task("D", null)], [event("E", -30, 60)]) === null, "bar: nothing soon");
ok(nextIs([task("Invoice", "14:00")], [event("Design\n review", 20, 80)]) === "Design review|in 20 min|soon", "bar: the first one, on one line");
ok(nextIs([task("A", "11:30"), task("B", "11:55")], [event("E", 11, 60)]) === "B|5 min late|late", "bar: the newest late task before what is soon");
ok(nextIs([task("A", "11:55")], [event("E", 10, 60)]) === "E|in 10 min|near" && nextIs([], [event("E", -3, 60)]) === "E|now|near", "bar: the last ten minutes, and just begun");
ok(nextIs([task("A", "12:00")], []) === "A|now|near" && nextIs([], [{ title: "Holiday", start: noon, end: noon + 600 * min }]) === null, "bar: due now; nothing for a whole day");
ok(Bar.iconsEach([3, 1, 0, 0, 0], 0, 400, 6) === 3 && Bar.iconsEach([3, 3, 3, 3, 3], 0, 250, 6) === 1 && Bar.iconsEach([3, 3, 3, 3, 3], 0, 100, 6) === 0, "bar: fewer icons when there is little room");
console.log("ok bar");

const DV = await load("utils/Devices.js", "signalIcon, deviceIcon, sortNetworks, sortDevices");
const net = (name, connected, known, signalStrength) => ({ name, connected, known, signalStrength });
ok(DV.sortNetworks([net("a", false, false, 0.9), net("b", false, true, 0.2), net("c", true, true, 0.1), net("d", false, true, 0.5)]).map(n => n.name).join("") === "cdba", "networks: connected, saved, strongest");
ok(DV.sortDevices([{ name: "", paired: false }, { name: "z", paired: true, connected: false }, { name: "b", paired: false, connected: false }]).map(d => d.name).join("") === "zb", "devices: paired first, no nameless strangers");
ok(DV.signalIcon(0.8) === "wifi" && DV.deviceIcon("audio-headset") === "headphones", "device icons");

const PB = await load("utils/Pbd.js", "props, get, set");
ok(PB.props('{"type":"b","data":true}\n{"type":"x","data":90}\n', ["has", "left"]).left === 90 && PB.props("", ["has"]) === null, "pbd properties");
const toml = readFileSync("pbd/dist/pbd.toml", "utf8");
ok(PB.get(toml, "profiles", "ac") === "balanced" && PB.get(toml, "battery", "charge_stop_threshold") === undefined, "reads pbd.toml, comments ignored");
const capped = PB.set(toml, "battery", "charge_stop_threshold", "80");
ok(PB.get(capped, "battery", "charge_stop_threshold") === "80" && PB.set(capped, "battery", "charge_stop_threshold", null) === toml, "adds and removes a key");
ok(PB.get(PB.set(toml, "profiles", "battery", '"power-saver"'), "profiles", "battery") === "power-saver" && PB.get(PB.set("", "suspend", "auto_suspend", "false"), "suspend", "auto_suspend") === "false", "changes a key, makes a missing table");
console.log("ok pbd");

const MO = await load("utils/Monitors.js", "saverMode");
const panel = (refreshRate, ...availableModes) => ({ width: 1920, height: 1080, refreshRate, availableModes });
ok(MO.saverMode(panel(144, "1920x1080@144.00Hz", "1920x1080@60.00Hz", "1920x1080@30.00Hz", "1280x720@48.00Hz")) === "1920x1080@60.00Hz", "slower rate, same size, not below 40 Hz");
ok(MO.saverMode(panel(60, "1920x1080@60.00Hz")) === "" && MO.saverMode(panel(60, "1920x1080@60.00Hz", "1920x1080@59.94Hz")) === "", "nothing worth switching to");
console.log("ok saver");
