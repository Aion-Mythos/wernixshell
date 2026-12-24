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
ok(B.list.length === 6 && B.list.every(s => B.current(s.value) === s.value), "the six bar styles");
ok(B.current("glass") === "pill" && B.current("line") === "straight" && B.current("nonsense") === "islands", "old bar styles move to a kept one");

const K = await load("utils/Colours.js", "fromExts, mostVivid");
const t = K.fromExts({ on_surface_variant: "#aabbcc", primary: "#010203" });
ok(t.onSurfaceVariant === "aabbcc" && t.primary === "010203", "exts keys: camelCase, no #");
ok(K.mostVivid(["#17191f", "#4d2e1e", "#685859"]) === "#4d2e1e" && K.mostVivid(["#101010", "#202020"]) === "#101010", "most vivid source colour");
console.log("ok colours");

const Cat = await load("utils/Categories.js", "chipsFor, present");
ok(Cat.chipsFor(["Network", "WebBrowser"]).join() === "Internet", "categories merge into chips");
ok(Cat.chipsFor(["Unknown"]).join() === "Other" && Cat.chipsFor([]).join() === "Other", "unknown -> Other");
ok(Cat.present([{ categories: ["Game"] }, { categories: ["Development"] }]).join() === "Development,Games", "chips in fixed order");

const R = await load("utils/Rows.js", "build, vertical, rowOf");
const sec = [{ title: "A", items: [1, 2, 3, 4, 5] }, { title: "", items: [6, 7] }, { title: "Empty", items: [] }];
const g = R.build(sec, 3);
ok(g.items.length === 7 && g.rows.length === 4, "rows: header + 2 rows + 1 row (empty section skipped)");
ok(g.rows[1].cells.map(c => c.index).join() === "0,1,2" && g.rows[2].cells.map(c => c.index).join() === "3,4", "flat indexes");
ok(R.vertical(g.rows, 2, 1) === 4, "down from last column lands on the last cell of a short row");
ok(R.vertical(g.rows, 4, 1) === 6, "down crosses into the next section, same column");
ok(R.vertical(g.rows, 0, -1) === 0, "up at the top stays");
ok(R.rowOf(g.rows, 5) === 3, "rowOf");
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

const Sun = await load("utils/Sun.js", "times, isNight, inWindow");
const london = Sun.times(new Date(2026, 5, 21, 12), 51.5, -0.12);      // midsummer: a long day, sunrise early and sunset late
ok(london.sunset - london.sunrise > 15 * 3600000 && london.sunset - london.sunrise < 17 * 3600000, "London midsummer day is about 16 h");
const eq = Sun.times(new Date(2026, 2, 20, 12), 0, 0);                  // equinox on the equator: about 12 h
ok(Math.abs((eq.sunset - eq.sunrise) / 3600000 - 12) < 0.3, "equator equinox day is about 12 h");
ok(Sun.times(new Date(2026, 5, 21, 12), 80, 0) === null, "polar day has no sunrise");
ok(Sun.inWindow(new Date(2026, 0, 1, 23, 0), "19:00", "07:00") && !Sun.inWindow(new Date(2026, 0, 1, 12, 0), "19:00", "07:00") && Sun.inWindow(new Date(2026, 0, 1, 3, 0), "19:00", "07:00"), "dark window wraps midnight");
ok(!Sun.inWindow(new Date(), "bad", "07:00"), "bad time text is ignored");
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
ok(parsed.length === 2 && parsed[0].section === "Window Actions" && parsed[0].title === "Window fullscreen", "keybind sections and titles");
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
ok(LP.BUILTIN.length === 4, "four built-in presets");
ok(LP.capture(cur).clockStyle === "digital" && LP.capture(cur).enabled === undefined, "capture keeps preset keys only");
const rt = LP.parse(LP.toJson("Mine", { clockStyle: "wordUr", clockScale: 1.2, enabled: true, bogus: 1 }), cur);
ok(rt.ok && rt.name === "Mine" && rt.values.clockStyle === "wordUr" && rt.values.clockScale === 1.2, "export then import");
ok(rt.values.enabled === undefined && rt.values.bogus === undefined, "import drops unknown and non-preset keys");
ok(LP.parse("{nope", cur).ok === false && LP.parse("{}", cur).ok === false, "import rejects junk");
ok(LP.sanitise({ clockStyle: 5, showDate: false }, cur).clockStyle === undefined, "import drops values of the wrong kind");
ok(LP.slug("My Calm Look!") === "my-calm-look", "slug");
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
