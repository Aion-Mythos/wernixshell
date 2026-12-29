// Run: node tests/depth.test.mjs  (every theme file: background < panel < tile < raised, and text stays readable)
import { readFileSync, writeFileSync, mkdtempSync, readdirSync } from "node:fs";
import { tmpdir } from "node:os";
const d = mkdtempSync(tmpdir() + "/w-");
writeFileSync(d + "/c.mjs", readFileSync("utils/Colours.js", "utf8").replace(/^\.pragma.*$/m, "") + "\nexport {ladder, lightness}");
const { ladder, lightness } = await import(d + "/c.mjs");
const lum = h => [0, 2, 4].map(i => parseInt(h.substr(i, 2), 16) / 255).map(v => v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4)
    .reduce((s, v, i) => s + v * [0.2126, 0.7152, 0.0722][i], 0);
const ratio = (a, b) => (Math.max(lum(a), lum(b)) + 0.05) / (Math.min(lum(a), lum(b)) + 0.05);
const read = f => JSON.parse(readFileSync(f, "utf8"));
const base = { dark: read("data/themes/wernixos/dark.json"), light: read("data/themes/wernixos/light.json") };
const fails = [];
let worst = { text: 99, onSurfaceVariant: 99 };
for (const dir of readdirSync("data/themes", { withFileTypes: true }).filter(e => e.isDirectory())) {
    for (const file of readdirSync("data/themes/" + dir.name)) {
        const theme = read(`data/themes/${dir.name}/${file}`), id = dir.name + "/" + file;
        const t = { ...base[theme.mode].colours, ...theme.colours }, x = ladder(t, theme.mode !== "light");
        const L = [x.background, x.panel, x.surface, x.surfaceHigh].map(lightness);
        if (L.some((v, i) => i && v - L[i - 1] < 0.02)) fails.push(`${id}: levels too close ${L.map(v => v.toFixed(3))}`);
        for (const [key, ink, min] of [["text", t.onSurface, 4.5], ["onSurfaceVariant", t.onSurfaceVariant, 3]]) {
            for (const level of ["panel", "surface", "surfaceHigh"]) {
                const r = ratio(ink, x[level]);
                worst[key] = Math.min(worst[key], r);
                // A theme whose own text is already fainter than this may not lose more than a fifth.
                if (r < Math.min(min, 0.8 * ratio(ink, t.background))) fails.push(`${id}: ${key} on ${level} ${r.toFixed(2)}`);
            }
        }
    }
}
if (Object.keys(ladder({}, true)).length) fails.push("unloaded tokens must give no colours");
console.log("lowest contrast: text", worst.text.toFixed(2), "dim", worst.onSurfaceVariant.toFixed(2));
if (fails.length) { console.log(fails.join("\n")); process.exit(1); }
console.log("ok");
