// Run: node tests/layout.test.mjs  (strips the QML-only ".pragma library" line first)
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
const load = async (f, exp) => {
    const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
    writeFileSync(p, readFileSync(f, "utf8").replace(/^\.pragma.*$/m, "") + `\nexport {${exp}}`);
    return import(p);
};
const ok = (c, m) => { if (!c) throw new Error("FAIL " + m); };
const L = await load("utils/Layout.js", "current, list, startResults");
ok(L.current("beginner") === "beginner" && L.current("ricer") === "ricer", "both layouts");
ok([undefined, null, "", "Beginner", 3].every(v => L.current(v) === "ricer"), "anything else is ricer");
ok(L.list.map(x => x.label).join() === "Ricer's Dream,Beginner Friendly", "names");
ok(L.startResults([{ kind: "app" }, { kind: "action" }, { kind: "window" }]).map(r => r.kind).join() === "app,window", "power actions are not one click away");
console.log("ok layout");
