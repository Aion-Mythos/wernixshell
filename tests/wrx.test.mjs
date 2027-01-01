// Run: node tests/wrx.test.mjs
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
writeFileSync(p, readFileSync("utils/Wrx.js", "utf8").replace(/^\.pragma.*$/m, "") + "\nexport { packages, snapshots, validName }");
const W = await import(p);
const ok = (c, m) => { if (!c) throw new Error("FAIL " + m); };

const out = [
    "aur/firefox-nightly 130.0-1 (+10 0.50)",
    "    Nightly build",
    "extra/firefox 129.0-1 (80 MiB 250 MiB) [installed]",
    "    Fast web browser",
    "error: something else"
].join("\n");
const list = W.packages(out, "firefox");
ok(list.length === 2, "two packages, other lines ignored");
ok(list[0].name === "firefox" && list[0].repo === "extra" && list[0].version === "129.0-1", "the exact name comes first");
ok(list[0].installed && !list[1].installed, "installed is marked");
ok(list[0].about === "Fast web browser", "description");
ok(W.packages("\x1b[1mextra/\x1b[0mvim 9.1-1 (Installed)\n    Editor", "x")[0].installed, "colour codes and the other mark");
ok(W.packages("aur/-evil 1-1\n    x", "x").length === 0, "a name that would read as an option is dropped");
ok(W.packages("", "x").length === 0, "nothing found");
ok(W.snapshots("a\nb-2\n\nerror: no\n").join() === "a,b-2", "snapshot names only");
ok(W.validName("before-drivers_1.0") && !W.validName("") && !W.validName("-x") && !W.validName(".x") && !W.validName("a b") && !W.validName("a".repeat(65)), "snapshot name rules, as wrx has them");
console.log("ok");
