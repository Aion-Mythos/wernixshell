// Run: node tests/wallpapers.test.mjs  (strips the QML-only ".pragma library" line first)
// Stepping through the wallpaper folder with the bar button, the IPC calls and the video playlist.
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
const load = async (f, exp) => {
    const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
    writeFileSync(p, readFileSync(f, "utf8").replace(/^\.pragma.*$/m, "") + `\nexport {${exp}}`);
    return import(p);
};
const ok = (c, m) => { if (!c) throw new Error("FAIL " + m); };
const W = await load("utils/Wallpapers.js", "isVideo, along, step, turn, label, matching, readList, toggled, pool, draw");
const { score } = await load("utils/Fuzzy.js", "score");

ok(W.isVideo("/w/a.MP4") && W.isVideo("/w/a.webm") && !W.isVideo("/w/mp4.png") && !W.isVideo(""), "videos by their ending");

const three = ["/w/a.png", "/w/b.png", "/w/c.png"];
ok(W.along(three, "/w/a.png", 1) === "/w/b.png" && W.along(three, "/w/b.png", -1) === "/w/a.png", "next and previous");
ok(W.along(three, "/w/c.png", 1) === "/w/a.png" && W.along(three, "/w/a.png", -1) === "/w/c.png", "wraps round both ways");
ok(W.along(three, "/w/a.png", 5) === "/w/c.png" && W.along(three, "/w/a.png", -7) === "/w/c.png", "several at once");
ok(W.along([], "/w/a.png", 1) === "" && W.along([], "", -1) === "", "no files");
ok(W.along(["/w/a.png"], "/w/a.png", 1) === "/w/a.png" && W.along(["/w/a.png"], "/w/a.png", -1) === "/w/a.png", "one file");
ok(W.along(three, "/else/x.png", 1) === "/w/a.png" && W.along(three, "/else/x.png", -1) === "/w/c.png", "not in the folder: from an end");

const mixed = ["/w/a.png", "/w/b.mp4", "/w/c.jpg", "/w/d.webm"];
ok(W.step(mixed, "/w/a.png", 1) === "/w/c.jpg" && W.step(mixed, "/w/c.jpg", 1) === "/w/a.png", "pictures stay with pictures");
ok(W.step(mixed, "/w/b.mp4", 1) === "/w/d.webm" && W.step(mixed, "/w/b.mp4", -1) === "/w/d.webm", "videos stay with videos");
ok(W.step(mixed, "/else/x.mkv", 1) === "/w/b.mp4", "a video from elsewhere goes to the first video");
ok(W.step(["/w/b.mp4"], "/else/x.png", 1) === "" && W.step([], "", 1) === "", "nothing of its kind");

// the wheel: one notch is 120, a touchpad sends many small parts of one
const roll = deltas => { let left = 0; return deltas.map(d => { const t = W.turn(left, d); left = t.left; return t.steps; }).join(); };
ok(roll([-120, -120]) === "1,1" && roll([120]) === "-1", "down is next, up is previous, one step each");
ok(roll([-40, -40, -40, -40]) === "0,0,1,0" && roll([-100, -100, -100, -60]) === "0,1,1,1", "small parts add up, and none is lost");
ok(roll([-240]) === "2", "two notches at once");
ok(roll([-100, 30, 90]) === "0,0,-1", "turning back starts anew");
ok(roll([0, 0]) === "0,0", "nothing");

// the search in the picker and in Settings
const many = ["/w/forest-lake.jpg", "/w/Sunset over Karachi.png", "/w/rain.mp4", "/w/a-lake.png", "/w/png-test.png"];
const found = q => W.matching(many, q, score).map(W.label).join("|");
ok(W.label("/w/a.b.png") === "a.b" && W.label("/w/plain") === "plain" && W.label("") === "", "the name without its ending");
ok(W.matching(many, "", score) === many && W.matching(many, "   ", score) === many, "nothing typed: the very same list, in its order");
ok(found("lake") === "a-lake|forest-lake", "the best match first");
ok(found("lake forest") === "forest-lake" && found("KARACHI sun") === "Sunset over Karachi", "words in any order and any case");
ok(found("fstlk") === "forest-lake", "letters may be left out");
ok(found("png") === "png-test" && found("mp4") === "", "the folder and the ending do not count");
ok(found("zebra") === "" && found("lake zebra") === "", "every word has to match");
ok(W.matching(["/w/x1.png", "/w/x2.png"], "x", score).join() === "/w/x1.png,/w/x2.png", "equal ones stay in order");

// favourites
ok(W.readList('["/w/a.png","/w/a.png",3,null,"","rel.png","/w/b.png"]').join() === "/w/a.png,/w/b.png", "only paths, once each");
for (const bad of ["", "{", "null", '{"a":1}', "3"]) ok(W.readList(bad).length === 0, "unusable: " + bad);
ok(W.toggled(["/w/a.png"], "/w/b.png").join() === "/w/a.png,/w/b.png" && W.toggled(["/w/a.png", "/w/b.png"], "/w/a.png").join() === "/w/b.png", "on and off");
ok(W.pool(three, ["/w/b.png", "/gone.png"], true).join() === "/w/b.png", "only favourites that are there");
ok(W.pool(three, ["/w/b.png"], false) === three && W.pool(three, ["/gone.png"], true) === three, "all while switched off, or while there is none");

// a random one
ok([0, 0.5, 0.99].map(r => W.draw(three, "/w/a.png", [], r)).join() === "/w/b.png,/w/c.png,/w/c.png", "never the same again");
ok(W.draw(three, "/w/a.png", ["/w/b.png"], 0) === "/w/c.png", "and not what another screen shows");
ok(W.draw(three, "/w/a.png", ["/w/b.png", "/w/c.png"], 0) === "/w/b.png", "unless there is nothing else");
ok(W.draw(["/w/a.png"], "/w/a.png", [], 0) === "" && W.draw([], "", [], 0) === "", "nothing to change to");
console.log("ok wallpapers");
