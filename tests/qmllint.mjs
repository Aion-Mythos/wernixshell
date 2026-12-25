// Run: node tests/qmllint.mjs  (needs qmllint from Qt 6.5+; set QMLLINT to its path if it is not on PATH)
// Fails on syntax errors in any .qml or .js file. Every other qmllint warning (unresolved Quickshell types,
// unqualified access...) is only counted, because Quickshell's own types are not available to the linter.
import { readdirSync, statSync, readFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";

const files = [];
const walk = d => readdirSync(d).forEach(n => {
    if (n === ".git" || n === "node_modules") return;
    const p = join(d, n);
    statSync(p).isDirectory() ? walk(p) : /\.(qml|js)$/.test(n) && files.push(p);
});
walk(".");

const bin = process.env.QMLLINT || "qmllint";
const out = join(mkdtempSync(join(tmpdir(), "qmllint-")), "report.json");
const run = spawnSync(bin, ["--json", out, ...files], { encoding: "utf8", maxBuffer: 256 << 20 });
if (run.error) { console.log(`FAIL cannot run ${bin}: ${run.error.message}`); process.exit(1); }
let report;
try {
    report = JSON.parse(readFileSync(out, "utf8"));
} catch {
    console.log(`FAIL ${bin} gave no JSON report (exit ${run.status}):\n${(run.stderr || run.stdout).trim()}`);
    process.exit(1);
}

let bad = 0;
const counts = {};
for (const f of report.files)
    for (const w of f.warnings) {
        if (w.id === "syntax") { console.log(`FAIL ${f.filename}:${w.line}:${w.column}: ${w.message}`); bad++; }
        else counts[w.id] = (counts[w.id] || 0) + 1;
    }

const other = Object.entries(counts).sort((a, b) => b[1] - a[1]);
const summary = other.map(([id, n]) => `${id}: ${n}`).join(", ") || "none";
console.log(`${bad ? "FAIL" : "ok"}: ${report.files.length} files, ${bad} syntax errors (other warnings, not enforced: ${summary})`);
if (bad) process.exit(1);
