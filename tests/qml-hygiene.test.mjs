// Run: node tests/qml-hygiene.test.mjs
// Guards the cleanup rules: no hex colours in QML code, no inline `component` blocks (one component per file),
// no console.log/TODO left behind, no properties named like signal handlers.
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";

const files = [];
const walk = d => readdirSync(d).forEach(n => {
    if (n === ".git" || n === ".claude" || n === "data" || n === "docs" || n === "tests" || n === "licenses") return;
    // The SDDM login theme runs outside the shell, so it cannot use Theme: it keeps its own default colours (theme.conf).
    if (n === "sddm") return;
    const p = join(d, n);
    statSync(p).isDirectory() ? walk(p) : /\.(qml|js)$/.test(n) && files.push(p);
});
walk(".");

let bad = 0;
const fail = (f, m) => { console.log(`FAIL ${f}: ${m}`); bad++; };
for (const f of files) {
    const code = readFileSync(f, "utf8").split("\n").filter(l => !l.trim().startsWith("//")).join("\n");
    if (/#[0-9a-fA-F]{6}\b|"#[0-9a-fA-F]{3,8}"/.test(code.replace(/"#" \+/g, ""))) fail(f, "hard-coded hex colour");
    if (/^\s*component\s/m.test(code)) fail(f, "inline component (move it to its own file)");
    if (/console\.log|TODO|FIXME/.test(code)) fail(f, "console.log/TODO");
    // Next to a property `accent`, QML reads `onAccent: value` as its change handler, so the colour silently stays black.
    if (/\bproperty\s+\S+\s+on[A-Z]|\bTheme\.on[A-Z]/.test(code)) fail(f, "property named like a signal handler (on + capital); the text colours are Theme.textOn...");
}
if (bad) process.exit(1);
console.log(`ok: ${files.length} files clean`);
