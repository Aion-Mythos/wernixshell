// Run: node tests/wallpaper-pair.test.mjs
// One wallpaper for light mode and one for dark: which one belongs up, at a start and after a change of mode, and that
// any order of picks and mode changes ends on the right one.
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import assert from "node:assert/strict";

const d = mkdtempSync(tmpdir() + "/w-");
writeFileSync(d + "/m.mjs", readFileSync("utils/WallpaperPair.js", "utf8").replace(/^\.pragma.*$/m, "") + "\nexport {read, keep, due, first, gone, corner}");
const { read, keep, due, first, gone, corner } = await import(d + "/m.mjs");

// ---------- the saved file ----------
const none = { light: "", dark: "" };
assert.deepEqual(read('{"light":"/w/l.png","dark":"/w/d.png"}'), { light: "/w/l.png", dark: "/w/d.png" });
for (const bad of ["", "{", "null", "[]", "3", '{"light":3,"dark":null}']) assert.deepEqual(read(bad), none, "unusable: " + bad);
assert.deepEqual(read('{"dark":"/w/d.png","more":1}'), { light: "", dark: "/w/d.png" });

// ---------- remembering ----------
const one = keep(none, "dark", "/w/d.png");
assert.deepEqual([one, none], [{ light: "", dark: "/w/d.png" }, { light: "", dark: "" }], "a new object, the old one is untouched");
assert.equal(keep(one, "dark", "/w/d.png"), one, "nothing new: the same object, so nothing is written");
assert.equal(keep(one, "light", ""), one, "no wallpaper is nothing to remember");

// ---------- after a change of mode ----------
const both = { light: "/w/l.png", dark: "/w/d.png" };
assert.equal(due(both, "light", "/w/d.png"), "/w/l.png");
assert.equal(due(both, "light", "/w/l.png"), "", "already up");
assert.equal(due(one, "light", "/w/d.png"), "", "that mode has none yet: the present one stays");

// ---------- at a start ----------
assert.equal(first(both, "dark", "/w/d.png"), "/w/d.png");
assert.equal(first(both, "light", "/w/d.png"), "/w/l.png", "the mode changed while the shell was not running");
assert.equal(first(both, "light", "/w/script.png"), "/w/script.png", "a script chose another one meanwhile");
assert.equal(first(one, "light", "/w/d.png"), "/w/d.png", "that mode has none yet");
assert.equal(first(both, "dark", ""), "/w/d.png", "path.txt is lost");
assert.equal(first(none, "dark", ""), "", "a first run");

// ---------- a picture that was deleted ----------
assert.ok(gone("/w/x.png", "/w", ["/w/a.png"]) && !gone("/w/a.png", "/w", ["/w/a.png"]));
assert.ok(!gone("/else/x.png", "/w", ["/w/a.png"]) && !gone("/w/sub/x.png", "/w", ["/w/a.png"]) && !gone("", "/w", []), "only what the folder can tell");

// ---------- the corner the hexagons start from ----------
for (let now = 0; now < 4; now++) {
    const seen = new Set();
    for (let i = 0; i < 300; i++) seen.add(corner(now, i / 300));
    assert.deepEqual([...seen].sort(), [0, 1, 2, 3].filter(c => c !== now), "one of the three others");
}

// ---------- any order ----------
// As services/Wallpapers.qml does it: looking whether the file is still there takes a while, and a pick calls it off.
let seed = 1; const roll = n => (seed = seed * 16807 % 2147483647) % n;
for (let run = 0; run < 3000; run++) {
    const missing = roll(3) === 0 ? "C" : "", s = { pair: none, mode: "dark", current: "A", due: "" };
    const want = { dark: "A", light: "" };                 // what a person expects
    const show = p => { s.due = ""; s.current = p; s.pair = keep(s.pair, s.mode, p); };
    const settle = () => { if (s.due === "") return; if (s.due === missing) show(s.current); else show(s.due); };
    show("A");
    const flip = () => {
        s.mode = s.mode === "dark" ? "light" : "dark";
        s.due = due(s.pair, s.mode, s.current);
        if (s.due === "") show(s.current);
    };
    for (let i = 0; i < 12; i++) [flip, settle, () => { const p = "ABD"[roll(3)]; show(p); }][roll(3)]();
    settle(); show("A"); flip(); settle(); show("B"); flip(); flip(); flip(); settle();
    assert.equal(s.current, "A", "back in the first mode");
    flip(); flip(); flip(); flip(); flip(); settle();
    assert.equal(s.current, "B", "and in the other");
}
console.log("ok: wallpaper pair");
