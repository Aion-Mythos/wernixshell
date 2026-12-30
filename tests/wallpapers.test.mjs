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
const W = await load("utils/Wallpapers.js", "isVideo, along, step, turn");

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
console.log("ok wallpapers");
