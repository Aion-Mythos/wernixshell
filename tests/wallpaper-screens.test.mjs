// Run: node tests/wallpaper-screens.test.mjs
// A wallpaper for each screen: which remembered place belongs to which screen, what a new one starts with, which one is the
// main screen, and that unplugging and plugging in again brings each one's own back.
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import assert from "node:assert/strict";

const d = mkdtempSync(tmpdir() + "/w-");
writeFileSync(d + "/m.mjs", readFileSync("utils/WallpaperScreens.js", "utf8").replace(/^\.pragma.*$/m, "") + "\nexport {read, places, arrange, acting, put, mirror, handover, inMode, keepMode, setMain}");
const { read, places, arrange, acting, put, mirror, handover, inMode, keepMode, setMain } = await import(d + "/m.mjs");

const scr = (name, id = "", x = 0, y = 0) => ({ name, id, x, y });
const common = { now: "/w/c.png", light: "", dark: "" };
const entry = (name, id, now, more = {}) => ({ name, id, now, light: "", dark: "", main: false, acting: false, ...more });

// ---------- the saved file ----------
for (const bad of ["", "{", "null", "{}", "3", '[3,null,{"id":"x"},{"name":""}]']) assert.deepEqual(read(bad), [], "unusable: " + bad);
assert.deepEqual(read('[{"name":"DP-1","now":"/w/a.png","light":3,"main":true,"more":1}]'), [entry("DP-1", "", "/w/a.png", { main: true })]);
const two = read('[{"name":"A","main":true,"acting":true},{"name":"B","main":true,"acting":true}]');
assert.deepEqual(two.map(e => [e.main, e.acting]), [[true, true], [false, false]], "only one can be the main one");

// ---------- which place belongs to which screen ----------
const saved = [entry("eDP-1", "Laptop 1", "/w/l"), entry("DP-3", "Dell 77", "/w/d"), entry("DP-4", "Dell 88", "/w/e"), entry("HDMI-A-1", "", "/w/h")];
assert.deepEqual(places(saved, [scr("eDP-1", "Laptop 1"), scr("DP-3", "Dell 77")]), [0, 1]);
assert.deepEqual(places(saved, [scr("DP-7", "Dell 88"), scr("DP-8", "Dell 77")]), [2, 1], "a dock gave them other names");
assert.deepEqual(places(saved, [scr("DP-3", "Dell 88"), scr("DP-4", "Dell 77")]), [2, 1], "the cables were swapped");
assert.deepEqual(places(saved, [scr("DP-3", "Projector")]), [-1], "another screen at the same socket is a new one");
assert.deepEqual(places(saved, [scr("DP-3"), scr("HDMI-A-1", "TV")]), [1, 3], "by name while the description is not known");
const twins = [entry("DP-1", "Twin", "/w/1"), entry("DP-2", "Twin", "/w/2")];
assert.deepEqual(places(twins, [scr("DP-2", "Twin"), scr("DP-1", "Twin")]), [1, 0], "two alike go by name");
assert.deepEqual(places(twins, [scr("DP-9", "Twin"), scr("DP-2", "Twin")]), [0, 1], "and never share a place");

// ---------- switching it on ----------
const L = scr("eDP-1", "Laptop", 1920, 0), D = scr("DP-1", "Dell", 0, 0), T = scr("DP-2", "TV", 0, -1080);
let list = arrange([], [L, D], common);
assert.deepEqual(list.map(e => [e.name, e.now, e.main, e.acting]), [["eDP-1", "/w/c.png", false, false], ["DP-1", "/w/c.png", true, true]], "all keep what they show; the top left one is the main one");
assert.equal(arrange(list, [L, D], common), list, "nothing new: the same list, so nothing is written");
assert.equal(arrange(list, [], common), list, "no screen at all for a moment");

// ---------- choosing ----------
list = put(list, 0, "/w/lap.png", "");
assert.deepEqual(list.map(e => e.now), ["/w/lap.png", "/w/c.png"]);
assert.equal(put(list, 0, "/w/lap.png", ""), list);
list = mirror(list, { now: "/w/main.png", light: "", dark: "" });
assert.equal(acting(list).now, "/w/main.png", "the main screen's place follows path.txt");

// ---------- unplugging and plugging in ----------
let away = arrange(list, [L], common);
assert.deepEqual([acting(away).name, away.find(e => e.main).name], ["eDP-1", "DP-1"], "another stands in for the main screen, which stays the main one");
assert.deepEqual(away.map(e => e.now), ["/w/lap.png", "/w/main.png"], "and keeps its own");
away = put(away, 0, "/w/new.png", "");
let back = arrange(away, [L, scr("DP-5", "Dell", 0, 0)], common);
assert.deepEqual([acting(back).name, acting(back).now, back[0].now, back.length], ["DP-5", "/w/main.png", "/w/new.png", 2], "back on another socket");
back = arrange(back, [L, D, T], { now: "/w/main.png", light: "/w/x.png", dark: "" });
assert.deepEqual([back[2].now, back[2].light, back[2].main, acting(back).name], ["/w/main.png", "/w/x.png", false, "DP-1"], "a new one starts with the common one, wherever it stands");
const moved = setMain(back, 2);
assert.deepEqual(arrange(moved, [L, D, T], common).map(e => [e.main, e.acting]), [[false, false], [false, false], [true, true]], "another main screen");
assert.equal(arrange([entry("X", "", "", { main: true, acting: true })], [scr("X", "Now known")], common)[0].id, "Now known", "the description is learned later");
assert.equal(arrange([entry("X", "Known", "/w/a", { main: true, acting: true })], [scr("X")], common)[0].id, "Known", "and not forgotten");

// Who the acting main screen is may change without its picture changing, and its light and dark ones still have to come along.
const alike = [entry("A", "", "/n", { light: "/x", dark: "/n", main: true, acting: true }), entry("B", "", "/n", { light: "/y", dark: "/n" })];
assert.equal(handover(alike, arrange(alike, [scr("B")], common))?.light, "/y", "another one stands in, with the same picture");
assert.equal(handover(alike, arrange(alike, [scr("A"), scr("B")], common)), null, "the same one");
const named = [entry("A", "Dell", "/n", { main: true, acting: true })];
assert.equal(handover(named, arrange(named, [scr("DP-9", "Dell")], common)), null, "it only has another name");
assert.equal(handover(alike, arrange(alike, [scr("A", "Now known"), scr("B")], common)), null, "or a description by now");
assert.equal(handover([], arrange([], [scr("A")], common)), null, "the very first one");
const same = [entry("A", "Twin", "/1", { main: true, acting: true }), entry("B", "Twin", "/2")];
assert.equal(handover(same, arrange(same, [scr("B", "Twin")], common))?.now, "/2", "two alike");
// While the picture is only filling in for one that cannot be read, the place keeps the real one.
assert.deepEqual(mirror(alike, { light: "/l", dark: "/d" })[0], { ...alike[0], light: "/l", dark: "/d" });

// ---------- together with light and dark ----------
list = [entry("A", "", "/a", { main: true, acting: true }), entry("B", "", "/bd", { light: "/bl", dark: "/bd" }), entry("C", "", "/c")];
let light = inMode(list, "light");
assert.deepEqual(light.map(e => e.now), ["/a", "/bl", "/c"], "each has its own pair; the main one is not touched here");
assert.equal(light[2].light, "/c", "without one yet it keeps what it shows");
assert.equal(inMode(light, "light"), light);
assert.equal(inMode(light, "dark")[1].now, "/bd");
light = put(light, 1, "/new", "light");
assert.deepEqual([light[1].now, light[1].light, light[1].dark], ["/new", "/new", "/bd"]);
light = put(light, 1, "/night", "dark", true);
assert.deepEqual([light[1].now, light[1].dark], ["/new", "/night"], "for the other mode: not on screen yet");
assert.deepEqual(keepMode(list, "light").map(e => e.light), ["", "/bd", "/c"], "switched on: what they show is for this mode");

// ---------- many docks later ----------
let long = [];
for (let i = 0; i < 90; i++) long = arrange(long, [scr("DP-" + i, "Id " + i)], common);
assert.ok(long.length <= 40 && long.some(e => e.main) && long.some(e => e.name === "DP-89"), "the oldest are forgotten, not the main one");
console.log("ok: wallpaper screens");
