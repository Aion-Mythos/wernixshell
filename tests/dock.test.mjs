// Run: node tests/dock.test.mjs
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
writeFileSync(p, readFileSync("utils/Dock.js", "utf8").replace(/^\.pragma.*$/m, "") + "\nexport { items, next, toggle, move, shown }");
const D = await import(p);
const ok = (c, m) => { if (!c) throw new Error("FAIL " + m); };
const wins = [{ appId: "term", address: "c" }, { appId: "web", address: "b" }, { appId: "term", address: "a" }, { appId: "", address: "d" }];
const got = D.items(["files", "web"], wins);
ok(got.map(i => i.id).join() === "files,web,term" && got.map(i => i.pinned).join() === "true,true,false", "pins first, then running, each once");
ok(got[0].windows.length === 0 && got[2].windows.join() === "c,a", "windows stay most recent first");
ok(D.next(["c", "a"], "x") === "c" && D.next(["c", "a"], "a") === "c" && D.next(["c", "a"], "c") === "a" && D.next([], "a") === "", "most recent, then cycle");
ok(D.toggle(["a"], "b").join() === "a,b" && D.toggle(["a", "b"], "a").join() === "b", "pin and unpin");
ok(D.move(["a", "b", "c"], "b", -1).join() === "b,a,c" && D.move(["a", "b"], "b", 1).join() === "a,b" && D.move(["a"], "x", 1).join() === "a", "reorder pins");
const it = [{ id: "a", pinned: true, windows: [] }, { id: "b", pinned: false, windows: ["1"] }, { id: "gone", pinned: true, windows: [] }];
ok(D.shown(it, true, id => id !== "gone").map(i => i.id).join() === "a,b", "uninstalled pins without a window are hidden");
ok(D.shown(it, false, () => true).map(i => i.id).join() === "a,gone", "running apps can be left out");
console.log("ok dock");
