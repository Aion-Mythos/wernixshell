// Run: node tests/layout.test.mjs  (strips the QML-only ".pragma library" line first)
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
const load = async (f, exp) => {
    const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
    writeFileSync(p, readFileSync(f, "utf8").replace(/^\.pragma.*$/m, "") + `\nexport {${exp}}`);
    return import(p);
};
const ok = (c, m) => { if (!c) throw new Error("FAIL " + m); };
const L = await load("utils/Layout.js", "current, list");
ok(L.current("beginner") === "beginner" && L.current("ricer") === "ricer", "both layouts");
ok([undefined, null, "", "Beginner", 3].every(v => L.current(v) === "ricer"), "anything else is ricer");
ok(L.list.map(x => x.label).join() === "Ricer's Dream,Beginner Friendly", "names");
console.log("ok layout");
