// Run: node tests/wallpaper.test.mjs
// The wallpaper transitions: whatever order pictures are asked for, load or fail in, the last one asked for ends up on
// screen; and every compiled shader belongs to the source next to it.
import { createHash } from "node:crypto";
import { existsSync, readFileSync, readdirSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import assert from "node:assert/strict";

const d = mkdtempSync(tmpdir() + "/w-");
writeFileSync(d + "/m.mjs", readFileSync("utils/WallpaperSwap.js", "utf8").replace(/^\.pragma.*$/m, "") + "\nexport {transition, effect, next, another, origin, point}");
const { transition, effect, next, another, origin, point } = await import(d + "/m.mjs");

// ---------- which transition ----------
for (const name of ["hexagons", "ascii", "circle", "pixels", "fade", "random", "none"]) assert.equal(transition(name), name);
for (const name of ["", undefined, null, 3, "toString", "spiral"]) assert.equal(transition(name), "hexagons", "unknown: the default");
assert.equal(effect("ascii", false, true), "ascii");
assert.equal(effect("spiral", false, true), "hexagons");
assert.equal(effect("hexagons", true, true), "fade", "no shaders in software rendering");
assert.equal(effect("none", true, true), "none");
assert.equal(effect("hexagons", false, false), "none", "animations off");
assert.equal(effect("random", false, true, "pixels"), "pixels", "random: the one that was drawn for this change");
assert.deepEqual([effect("random", true, true, "pixels"), effect("random", false, false, "pixels")], ["fade", "none"]);
assert.equal(effect("circle", false, true, "pixels"), "circle", "anything else goes by the setting");
for (const last of ["hexagons", "ascii", "circle", "pixels", "fade", ""]) {
    const seen = new Set();
    for (let i = 0; i < 300; i++) seen.add(another(last, i / 300));
    assert.deepEqual([...seen].sort(), ["ascii", "circle", "fade", "hexagons", "pixels"].filter(n => n !== last), "a different one each time, never none");
}

// ---------- where the circle grows from: screen coordinates of the screen ----------
const left = { x: 0, y: 0, width: 1280, height: 720 }, right = { x: 1280, y: -200, width: 720, height: 1280 }, button = { x: 30, y: 600 };
assert.deepEqual(origin(left, { x: 100, y: 90 }, button), { x: 100, y: 90 }, "the pointer");
assert.deepEqual(origin(right, { x: 1300, y: 0 }, null), { x: 20, y: 200 }, "on the screen beside it, in its own coordinates");
assert.deepEqual(origin(right, { x: 100, y: 90 }, button), button, "the pointer is on another screen");
assert.deepEqual(origin(left, null, button), button, "the pointer is unknown");
assert.deepEqual(origin(right, null, null), { x: 360, y: 640 }, "and there is no bar button");
assert.deepEqual(point('{"x": 12, "y": -3}\n'), { x: 12, y: -3 });
for (const text of ["", "HYPRLAND_INSTANCE_SIGNATURE not set!", "null", '{"x": "1"}']) assert.equal(point(text), null, "no answer: " + text);

// ---------- which picture ----------
// Two layers as in StillWallpaper.qml. `bad` pictures fail to load; `cached` ones are ready at once, with no signal.
function screen(bad = [], cached = []) {
    const s = { front: "", back: "", status: "null", wanted: "", running: false, hurried: 0, seen: [], effects: 0 };
    s.step = fresh => {
        const what = next({ wanted: s.wanted, front: s.front, back: s.back, ready: s.status === "ready", failed: s.status === "error", running: s.running, fresh });
        if (what === "load") {
            s.back = s.wanted; s.status = cached.includes(s.back) ? "ready" : "loading";
            if (s.status === "ready") s.step(false);
        } else if (what === "show") swap();
        else if (what === "start") { s.running = true; s.effects++; }
        else if (what === "hurry") s.hurried++;
        else assert.equal(what, "wait");
    };
    const swap = () => { [s.front, s.back] = [s.back, s.front]; s.status = s.back ? "ready" : "null"; s.running = false; s.seen.push(s.front); s.step(false); };
    s.ask = p => { s.wanted = p; s.step(true); };
    s.load = () => { if (s.status === "loading") { s.status = bad.includes(s.back) ? "error" : "ready"; s.step(false); } };
    s.finish = () => { if (s.running) swap(); };
    s.reload = () => { if (s.back && !s.running) { s.status = "loading"; s.load(); } };      // the screen or the fit changed
    s.settle = () => { for (let i = 0; i < 9; i++) { s.load(); s.finish(); } };
    return s;
}
let s = screen();
s.ask("A"); s.load();
assert.deepEqual([s.front, s.effects], ["A", 0], "the first picture has no transition");
s.ask("B"); s.load();
assert.ok(s.running); s.finish();
assert.equal(s.front, "B");
s.ask("A");                                            // still loaded in the hidden layer, so no signal comes
assert.ok(s.running, "back to the picture in the hidden layer"); s.finish();
assert.equal(s.front, "A");
s.reload();
assert.deepEqual([s.front, s.running], ["A", false], "the hidden picture loading again is not a change of wallpaper");

s = screen(); s.ask("A"); s.settle(); s.ask("B"); s.load();
s.ask("C"); s.ask("D");
assert.ok(s.hurried > 0, "a newer request hurries the running transition");
s.settle();
assert.deepEqual(s.seen, ["A", "B", "D"], "A > B > C > D: ends on D, C is skipped");

s = screen(); s.ask("A"); s.settle(); s.ask("B"); s.load(); s.ask("A"); s.settle();
assert.equal(s.front, "A", "A > B > A during the transition");
s = screen(); s.ask("A"); s.settle(); s.ask("B"); s.ask("A"); s.settle();
assert.deepEqual([s.front, s.effects], ["A", 0], "A > B > A while B loads: nothing moves");

s = screen(["X"]); s.ask("A"); s.settle(); s.ask("X"); s.settle();
assert.deepEqual([s.front, s.running], ["A", false], "a picture that fails leaves the old one up");
s.ask("B"); s.settle(); assert.equal(s.front, "B", "and the next one works");
s = screen(["X"]); s.ask("X"); s.settle(); s.ask("A"); s.settle();
assert.deepEqual([s.front, s.effects], ["A", 0], "the first picture failed");
const bad = ["X"]; s = screen(bad); s.ask("A"); s.settle(); s.ask("X"); s.settle(); bad.pop(); s.ask("A"); s.ask("X"); s.settle();
assert.equal(s.front, "X", "a failed picture is tried again");
s = screen([], ["B", "C"]); s.ask("A"); s.settle(); s.ask("B"); s.finish(); s.ask("C"); s.finish();
assert.equal(s.front, "C", "pictures another screen already loaded");

// Any order at all.
let seed = 1; const roll = n => (seed = seed * 16807 % 2147483647) % n;
for (let run = 0; run < 3000; run++) {
    s = screen(["X"], roll(2) ? ["C"] : []);
    let good = "";
    for (let i = 0; i < 14; i++) [() => { const p = "ABCDX"[roll(5)]; s.ask(p); }, s.load, s.finish, s.reload][roll(4)]();
    good = "ABCD"[roll(4)]; s.ask(good); s.settle();
    assert.deepEqual([s.front, s.running], [good, false]);
}

// ---------- the shaders ----------
const dir = "assets/shaders/", sources = readdirSync(dir).filter(f => f.endsWith(".frag"));
assert.deepEqual(sources, ["ascii.frag", "circle.frag", "hexagons.frag", "pixels.frag"]);
const sums = readFileSync(dir + "sources.sha256", "utf8");
for (const f of sources) {
    assert.ok(existsSync(`${dir}${f}.qsb`), f + " is compiled");
    // The checksums of both files, as compile.sh wrote them: a change to either without it shows here.
    for (const file of [f, f + ".qsb"])
        assert.ok(sums.includes(createHash("sha256").update(readFileSync(dir + file)).digest("hex") + "  " + file + "\n"), `${file} changed: run ${dir}compile.sh`);
}
console.log("ok: wallpaper");
