// Run: node tests/typography.test.mjs
// Guards the type rules (see services/Theme.qml): one typeface for all text, a short list of sizes, no italics and no
// light weights. The lock screen and the desktop widgets are display pieces with their own rules, so they are skipped.
import { readdirSync, readFileSync } from "node:fs";

const sizes = [11, 12, 13, 15, 18, 22, 28, 44];         // text; anything from 64 up is a big figure such as the clock
const files = [];
const walk = dir => readdirSync(dir, { withFileTypes: true }).forEach(e => {
    const p = dir + "/" + e.name;
    if (p === "modules/lock" || p.startsWith("modules/wallpaper/Desktop")) return;
    e.isDirectory() ? walk(p) : p.endsWith(".qml") && files.push(p);
});
["modules", "components"].forEach(walk);

let bad = 0;
const fail = (f, m) => { console.log(`FAIL ${f}: ${m}`); bad++; };
for (const f of files) {
    const code = readFileSync(f, "utf8");
    for (const m of code.matchAll(/pixelSize: *(?:[^;}\n?]*\? *(\d+) *: *(\d+)|(\d+)(?! *[*.\d]))/g))
        for (const n of m.slice(1).filter(Boolean).map(Number))
            if (!sizes.includes(n) && n < 64) fail(f, `text size ${n} is not one of ${sizes.join(", ")}`);
    if (/font\.italic: true/.test(code)) fail(f, "italic text");
    if (/Font\.(Thin|ExtraLight|Light)\b/.test(code)) fail(f, "a light weight");
}
if (files.length < 100) fail("tests", "found too few files");
if (bad) process.exit(1);
console.log(`ok: ${files.length} files follow the type rules`);
