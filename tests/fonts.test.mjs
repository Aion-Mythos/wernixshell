// Run: node tests/fonts.test.mjs
// Guards lazy font loading (services/BundledFonts.qml + utils/Fonts.js): every bundled font file belongs to exactly one
// family, every family the shell names is bundled (or is a system font on purpose), and nothing else loads fonts.
import { readFileSync, readdirSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";

const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
writeFileSync(p, readFileSync("utils/Fonts.js", "utf8").replace(/^\.pragma.*$/m, "") + "\nexport {files, clockFamilies, filesFor}");
const { files, clockFamilies, filesFor } = await import(p);
const ok = (c, m) => { if (!c) throw new Error("FAIL " + m); };

// Each file in assets/fonts is in the map exactly once, and each mapped file exists.
const onDisk = readdirSync("assets/fonts").filter(f => f.endsWith(".woff2")).map(f => f.replace(/\.woff2$/, ""));
const mapped = Object.values(files).flat();
for (const f of onDisk) ok(mapped.filter(m => m === f).length === 1, `${f}.woff2 is mapped to exactly one family`);
for (const f of mapped) ok(onDisk.includes(f), `${f}.woff2 exists`);

// Every family the shell names is bundled. Anurati is the one system-only font (personal-use licence, not bundled).
const systemOnly = ["Anurati"];
const named = new Set();
const theme = readFileSync("services/Theme.qml", "utf8");
for (const m of theme.matchAll(/property string font\w*:[^\n]*/g))
    for (const q of m[0].matchAll(/"([^"]+)"/g)) named.add(q[1]);
const desk = readFileSync("modules/settings/pages/DesktopAdvanced.qml", "utf8").match(/settingId: "desk.clockFont"[\s\S]*?current:/)[0];
for (const m of desk.matchAll(/value: "([^"]+)"/g)) if (m[1] !== "auto") named.add(m[1]);
const page = readFileSync("modules/settings/pages/Fonts.qml", "utf8");
for (const list of page.matchAll(/choices: \[[^\]]*\]/g)) for (const m of list[0].matchAll(/"([^"]+)"/g)) named.add(m[1]);
for (const m of readFileSync("modules/settings/pages/FontsAdvanced.qml", "utf8").matchAll(/value: "(Material Symbols [^"]+)"/g)) named.add(m[1]);
for (const block of readFileSync("config/Settings.qml", "utf8").matchAll(/fonts: \{[^}]*\}/g))
    for (const m of block[0].matchAll(/: "([^"]+)"/g)) named.add(m[1]);
ok(named.size > 40, "found the families the shell names");
for (const f of named) ok(files[f] || systemOnly.includes(f), `family "${f}" is bundled`);

// The desktop clock styles ask for the families DesktopClock.qml draws them in.
const t = { poster: "P", sub: "S", tech: "T", dots: "D", clock: "C", heading: "H", script: "R" };
ok(clockFamilies("poster", "auto", t).join() === "P,S", "poster clock");
ok(clockFamilies("greeting", "auto", t).join() === "T,D", "greeting clock");
ok(clockFamilies("big", "auto", t).join() === "C,H,R", "big clock");
ok(clockFamilies("stacked", "auto", t).join() === "C,R" && clockFamilies("minimal", "auto", t).join() === "C,R", "stacked and minimal clocks");
ok(clockFamilies("greeting", "Orbitron", t).join() === "Orbitron", "a chosen clock font replaces the style's own");
const clock = readFileSync("modules/wallpaper/DesktopClock.qml", "utf8");
const styleFonts = name => [...clock.match(new RegExp(`Component \\{ id: ${name}[\\s\\S]*?\\n    \\}`))[0].matchAll(/fam\(Theme\.font(\w+)\)/g)].map(m => m[1].toLowerCase());
const key = { poster: "poster", sub: "sub", tech: "tech", dots: "dots", clock: "clock", heading: "heading", script: "script" };
for (const style of ["poster", "greeting", "big", "stacked", "minimal"]) {
    const want = [...new Set(styleFonts(style).map(k => t[key[k]]))].sort().join();
    ok(clockFamilies(style, "auto", t).slice().sort().join() === want, `clock style "${style}" matches DesktopClock.qml (${want})`);
}

// filesFor: each file once, unknown families skipped.
ok(filesFor(["Rubik", "Rubik", "Some System Font"]).join() === "rubik-variable", "filesFor dedupes and skips");
ok(filesFor(["toString", "__proto__", "constructor", "Rubik"]).join() === "rubik-variable", "filesFor ignores names inherited from Object");

// Only BundledFonts loads the shell's fonts (the SDDM login theme runs outside the shell and keeps its own).
const qml = [];
const walk = dir => readdirSync(dir, { withFileTypes: true }).forEach(e => {
    const q = dir + "/" + e.name;
    if (["./.git", "./.claude", "./tests", "./packaging/sddm"].includes(q)) return;
    e.isDirectory() ? walk(q) : q.endsWith(".qml") && qml.push(q);
});
walk(".");
for (const f of qml) ok(f === "./services/BundledFonts.qml" || !/FontLoader\s*\{/.test(readFileSync(f, "utf8")), `${f} has no FontLoader`);
console.log("ok");
