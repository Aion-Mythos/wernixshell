// Run: node tests/windows.test.mjs
// The window switcher and the window previews: which windows, in what order, which one is selected, how big the tiles are.
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";

const names = ["switchable", "focused", "order", "start", "step", "selectedAfter", "fit"];
const code = readFileSync("utils/Windows.js", "utf8").replace(/^\s*\.pragma library.*$/m, "");
const W = new Function(`${code}\nreturn { ${names.join(", ")} };`)();
const test = (name, f) => { f(); console.log("ok:", name); };

test("windows that can't be shown are left out", () => {
    assert.equal(W.switchable({ mapped: true, hidden: false, grouped: [] }), true);
    assert.equal(W.switchable({}), true, "a new window, not asked about yet");
    assert.equal(W.switchable(undefined), true);
    assert.equal(W.switchable({ mapped: false }), false);
    assert.equal(W.switchable({ mapped: true, hidden: true, grouped: [] }), false, "swallowed by another window");
    assert.equal(W.switchable({ mapped: true, hidden: true, grouped: ["0x1", "0x2"] }), true, "a tab of a group: going to it shows it");
});
test("the last focused address goes to the front once", () => {
    assert.deepEqual(W.focused(["a", "b", "c"], "c"), ["c", "a", "b"]);
    assert.deepEqual(W.focused([], "a"), ["a"]);
    assert.deepEqual(W.focused(["a", "b"], ""), ["a", "b"]);
    const list = ["a", "b"];
    assert.equal(W.focused(list, "a"), list, "no change, no new list");
});
test("own order first, then what Hyprland remembers, then the never focused ones", () => {
    const w = [{ address: "a", history: 2 }, { address: "b", history: -1 }, { address: "c", history: 0 }, { address: "d", history: 1 }, { address: "e" }];
    assert.deepEqual(W.order(w, []).map(x => x.address), ["c", "d", "a", "b", "e"]);
    assert.deepEqual(W.order(w, ["e", "gone", "a"]).map(x => x.address), ["e", "a", "c", "d", "b"]);
    assert.equal(w[0].address, "a", "the list given is not touched");
});
test("it opens on the previous window", () => {
    assert.equal(W.start(3, true, false), 1);
    assert.equal(W.start(3, true, true), 2, "backwards: the least recent");
    assert.equal(W.start(3, false, false), 0, "on an empty workspace: the last window");
    assert.equal(W.start(1, true, false), 0);
    assert.equal(W.start(1, true, true), 0);
    assert.equal(W.start(0, false, false), -1);
});
test("steps go round", () => {
    assert.equal(W.step(0, 1, 3), 1);
    assert.equal(W.step(2, 1, 3), 0);
    assert.equal(W.step(0, -1, 3), 2);
    assert.equal(W.step(1, -7, 3), 0);
    assert.equal(W.step(0, 1, 0), -1);
});
test("the selection stays on its window, or moves to the neighbour when that closes", () => {
    assert.equal(W.selectedAfter(["a", "b", "c"], "c", 1), 2);
    assert.equal(W.selectedAfter(["a", "c"], "b", 1), 1);
    assert.equal(W.selectedAfter(["a", "b"], "c", 2), 1);
    assert.equal(W.selectedAfter([], "c", 0), -1);
});
test("tiles are as big as they may be, then shrink together, then scroll", () => {
    const opts = { room: 1000, max: 200, min: 80, minWidth: 120, gap: 10, pad: 16 };
    const one = W.fit([16 / 9], opts);
    assert.deepEqual([one.height, one.widths, one.total], [200, [356], 372]);
    const four = W.fit([1.6, 1.6, 1.6, 1.6], opts);
    assert.ok(four.height < 200 && four.height >= 80 && four.total <= 1000 && four.total > 950, JSON.stringify(four));
    const many = W.fit(Array(30).fill(1.6), opts);
    assert.equal(many.height, 80);
    assert.ok(many.total > 1000);
    assert.equal(W.fit([], opts).total, 0);
});
test("very tall and very wide windows keep a usable tile", () => {
    const f = W.fit([0.1, 9, 0, NaN], { room: 5000, max: 200, min: 80, minWidth: 120, gap: 10, pad: 16 });
    assert.equal(f.widths[0], 120);
    assert.equal(f.widths[1], 440);
    assert.equal(f.widths[2], 356, "no size known: as a wide screen");
    assert.equal(f.widths[3], 356);
});
