// Run: node tests/snap.test.mjs
// Snap layouts (utils/Snap.js): where each zone is, which one the pointer asks for while dragging, moving through the
// picker, and what is sent to Hyprland.
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
const names = "zones, zoneId, monitorBox, area, gaps, place, layouts, layoutOf, step, press, dragZone, monitorAt, same, inZone, carried, origin, remember, remaining, candidates, grid, snapCommand, backCommand";
writeFileSync(p, readFileSync("utils/Snap.js", "utf8").replace(/^\.pragma.*$/m, "") + `\nexport {${names}}`);
const S = await import(p);
const ok = (c, m) => { if (!c) throw new Error("FAIL " + m); };
const eq = (a, b, m) => ok(JSON.stringify(a) === JSON.stringify(b), m + ": " + JSON.stringify(a) + " is not " + JSON.stringify(b));
const list = r => [r.x, r.y, r.width, r.height];

// ---- the monitor: its size in logical pixels, less what the bar takes ----
const plain = { name: "DP-1", id: 0, x: 0, y: 0, width: 1920, height: 1080, scale: 1, transform: 0, reserved: [0, 0, 0, 0] };
const mon = o => ({ ...plain, ...o });
eq(list(S.monitorBox(mon({}))), [0, 0, 1920, 1080], "a plain monitor");
eq(list(S.monitorBox(mon({ width: 2560, height: 1440, scale: 1.5 }))), [0, 0, 1707, 960], "fractional scale, rounded as Hyprland does");
eq(list(S.monitorBox(mon({ transform: 1 }))), [0, 0, 1080, 1920], "turned by 90 degrees");
eq(list(S.monitorBox(mon({ transform: 7, width: 2560, height: 1440, scale: 1.25 }))), [0, 0, 1152, 2048], "turned, mirrored and scaled");
eq(list(S.monitorBox(mon({ transform: 2 }))), [0, 0, 1920, 1080], "upside down");
eq(list(S.area(mon({ x: -1920, y: -200, reserved: [52, 10, 4, 48] }))), [-1868, -190, 1864, 1022], "negative offset, reserved left, top, right, bottom");
eq(list(S.area({ x: 0, y: 0, width: 800, height: 600 })), [0, 0, 800, 600], "nothing known of scale and reserved");

// ---- gaps, as `getoption` gives them ----
eq(S.gaps("5 6 7 8"), { top: 5, right: 6, bottom: 7, left: 8 }, "four sides");
eq(S.gaps("5"), { top: 5, right: 5, bottom: 5, left: 5 }, "one for all");
eq(S.gaps(undefined), { top: 0, right: 0, bottom: 0, left: 0 }, "nothing");
eq(S.gaps("-3 x 2 2"), { top: 0, right: 0, bottom: 2, left: 2 }, "nonsense counts as none");

// ---- the zones ----
const style = { inner: S.gaps("5"), outer: S.gaps("20"), border: 2 };
const none = { inner: S.gaps("0"), outer: S.gaps("0"), border: 0 };
const hd = S.area(mon({}));
eq(list(S.place("left", hd, none)), [0, 0, 960, 1080], "left half");
eq(list(S.place("full", hd, none)), [0, 0, 1920, 1080], "full");
eq(list(S.place("left", hd, style)), [22, 22, 931, 1036], "left half with gaps and border");
eq(list(S.place("right", hd, style)), [967, 22, 931, 1036], "right half with gaps and border");
eq(list(S.place("top-right", hd, style)), [967, 22, 931, 511], "a quarter");
eq(list(S.place("centre", hd, none)), [320, 90, 1280, 900], "centred");
{
    const c = S.place("centre", S.area(mon({ width: 1367, height: 769 })), style);
    ok(Math.abs(c.x * 2 + c.width - 1367) <= 1 && Math.abs(c.y * 2 + c.height - 769) <= 1, "centred on an odd size");
}
eq(S.place("nowhere", hd, style), null, "no such zone");
// Every layout, on many monitors: whole pixels, inside the area, and neighbours exactly two inner gaps and two borders apart.
const monitors = [mon({}), mon({ width: 1367, height: 769 }), mon({ width: 2560, height: 1440, scale: 1.5, x: -1707, y: -3 }), mon({ width: 3840, height: 2160, scale: 1.75, reserved: [52, 0, 0, 0] }),
                  mon({ transform: 1, x: 1920, y: -420, reserved: [0, 33, 0, 48] }), mon({ width: 1280, height: 721, reserved: [0, 0, 0, 47] }), mon({ width: 5120, height: 1440 })];
for (const m of monitors) for (const st of [none, style, { inner: S.gaps("3 4 5 6"), outer: S.gaps("7 8 9 10"), border: 1 }]) {
    const a = S.area(m), o = st.outer, name = `${m.width}x${m.height}@${m.scale}`;
    ok(S.layouts(a, st).length === 7, name + " has all layouts");
    for (const l of S.layouts(a, st)) {
        const rects = l.zones.map(z => S.place(z, a, st));
        for (const r of rects) {
            ok(list(r).every(Number.isInteger), name + " whole pixels");
            ok(r.x >= a.x + o.left + st.border && r.y >= a.y + o.top + st.border && r.x + r.width <= a.x + a.width - o.right - st.border
               && r.y + r.height <= a.y + a.height - o.bottom - st.border, name + " " + l.id + " inside");
        }
        for (const r of rects) for (const s of rects) {
            if (r === s) continue;
            const apart = s.x - (r.x + r.width), below = s.y - (r.y + r.height);
            ok(apart >= 0 || below >= 0 || r.x - (s.x + s.width) >= 0 || r.y - (s.y + s.height) >= 0, name + " " + l.id + " do not overlap");
            if (apart >= 0 && apart < 60) eq(apart, st.inner.left + st.inner.right + 2 * st.border, name + " " + l.id + " side by side");
            if (below >= 0 && below < 60) eq(below, st.inner.top + st.inner.bottom + 2 * st.border, name + " " + l.id + " on top of each other");
        }
        if (l.id !== "centre") {
            eq(Math.min(...rects.map(r => r.x)), a.x + o.left + st.border, name + " " + l.id + " starts at the left");
            eq(Math.max(...rects.map(r => r.x + r.width)), a.x + a.width - o.right - st.border, name + " " + l.id + " ends at the right");
            eq(Math.max(...rects.map(r => r.y + r.height)), a.y + a.height - o.bottom - st.border, name + " " + l.id + " ends at the bottom");
        }
    }
}

// ---- which layouts ----
eq(S.layouts(hd, none).map(l => l.id), ["halves", "thirds", "two-one", "one-two", "quarters", "full", "centre"], "on a wide monitor");
eq(S.layouts(hd, none)[2].zones, ["left-two-thirds", "right-third"], "two thirds and one third");
const tall = S.area(mon({ transform: 1 }));
eq(S.layouts(tall, none)[0].zones, ["top", "bottom"], "halves of a tall monitor lie on top of each other");
eq(S.layouts(tall, none)[1].zones, ["top-third", "middle-row", "bottom-third"], "and so do the thirds");
eq(S.layouts({ x: 0, y: 0, width: 560, height: 400 }, none).map(l => l.id), ["halves", "quarters", "full", "centre"], "thirds are too narrow here");
eq(S.layouts({ x: 0, y: 0, width: 150, height: 100 }, none).map(l => l.id), ["full"], "a tiny screen has only the whole of it");
for (const z of Object.keys(S.zones)) ok(S.zones[z].label !== "", z + " has a name");
const tiny = S.place("left-third", { x: 0, y: 0, width: 90, height: 40 }, style);
ok(tiny.width >= 20 && tiny.height >= 20, "never smaller than Hyprland allows");
eq(["left", "Top-Left", " center ", "maximise", "nope", "constructor", ""].map(S.zoneId), ["left", "top-left", "centre", "full", "", "", ""], "names in a command");
eq([S.layoutOf("left", hd, none).id, S.layoutOf("top-left", hd, none).id, S.layoutOf("left-third", hd, none).id, S.layoutOf("left-two-thirds", hd, none).id], ["halves", "quarters", "thirds", "two-one"], "the layout a zone is from");
eq(S.layoutOf("left", tall, none).zones, ["left", "right"], "a side half on a tall monitor still has its other half");

// ---- the picker: arrows and numbers ----
const cards = [2, 3, 2, 2, 4, 1, 1, 1];           // zones per card, four to a row
const at = (card, zone) => S.layouts(hd, none)[card]?.zones[zone];
const targets = S.layouts(hd, none).flatMap((l, c) => l.zones.map(z => ({ card: c, zone: z, x: (c % 4) * 1.3 + S.zones[z].unit[0] + S.zones[z].unit[2] / 2, y: Math.floor(c / 4) * 1.6 + S.zones[z].unit[1] + S.zones[z].unit[3] / 2 })));
const go = (from, ...moves) => { let i = targets.findIndex(t => t.card === from[0] && t.zone === from[1]); for (const [x, y] of moves) i = S.step(targets, i, x, y); return [targets[i].card, targets[i].zone]; };
const R = [1, 0], L = [-1, 0], U = [0, -1], D = [0, 1];
eq(go([0, "left"], R), [0, "right"], "to the other half");
eq(go([0, "left"], R, R), [1, "left-third"], "on to the next picture");
eq(go([0, "left"], L), [0, "left"], "nothing further left");
eq(go([0, "left"], U), [0, "left"], "nothing further up");
eq(go([0, "right"], D), [4, "top-right"], "down to the picture under it");
eq(go([0, "right"], D, D), [4, "bottom-right"], "down inside the quarters");
eq(go([4, "bottom-right"], R), [5, "full"], "a big one beside it");
eq(go([4, "top-left"], U), [0, "left"], "back up");
eq(S.step([], -1, 1, 0), -1, "nothing to choose from");
eq(S.press(-1, 1, cards), { card: 0, zone: -1 }, "1: the halves, now wait for which");
eq(S.press(0, 2, cards), { card: 0, zone: 1 }, "then 2: the right one");
eq(S.press(-1, 6, cards), { card: 5, zone: 0 }, "a picture with one zone needs one number");
eq(S.press(0, 3, cards), null, "there is no third half");
eq(S.press(-1, 9, cards), null, "nor a ninth picture");
eq(S.press(-1, 0, cards), null, "nor a zeroth");
ok(at(0, 0) === "left", "order of the halves");

// ---- dragging to an edge ----
const box = S.monitorBox(mon({ x: -1920, y: 100 }));
const drag = (x, y) => S.dragZone({ x, y }, box);
eq(drag(-1920, 600), "left", "left edge");
eq(drag(-1, 600), "right", "right edge");
eq(drag(-1000, 100), "full", "top edge");
eq(drag(-1000, 1179), "", "the bottom edge is nothing");
eq([drag(-1920, 100), drag(-1, 100), drag(-1920, 1179), drag(-1, 1179)], ["top-left", "top-right", "bottom-left", "bottom-right"], "corners");
eq([drag(-1920, 250), drag(-1800, 100), drag(-1800, 1179)], ["top-left", "top-left", "bottom-left"], "near a corner along the edge");
eq([drag(-1900, 600), drag(-960, 640), drag(-1880, 140)], ["", "", ""], "not at an edge");
eq(drag(500, 600), "", "on another monitor");
eq(S.monitorAt({ x: -5, y: 300 }, [mon({}), mon({ name: "L", x: -1920 })])?.name, "L", "the monitor under the pointer");
eq(S.monitorAt({ x: 1919, y: 0 }, [mon({}), mon({ name: "R", x: 1920 })])?.name, "DP-1", "the last pixel is still this one");
eq(S.monitorAt({ x: 0, y: -50 }, [mon({})]), null, "none");

// ---- where a window was before ----
const client = o => ({ address: "0x55aa", floating: false, fullscreen: 0, at: [100, 120], size: [600, 400], monitor: 0, workspace: { name: "1" }, mapped: true, hidden: false, ...o });
const left = S.place("left", hd, style), right = S.place("right", hd, style);
const placed = r => ({ floating: true, at: [r.x, r.y], size: [r.width, r.height] });
ok(S.same(left, client(placed(left))) && !S.same(left, client(placed(right))) && !S.same(null, client({})), "in a zone or not");
ok(S.same(left, client({ ...placed(left), at: [left.x + 1, left.y - 1] })), "a pixel off is the same");
const one = mon({}), two = mon({ name: "DP-2", id: 1, x: 1920, width: 1280, height: 720 });
const r1 = S.remember(undefined, client({}), left, one);
eq(r1, { tiled: true, box: null, monitor: "DP-1", zone: left }, "it was tiled");
eq(S.remember(r1, client(placed(left)), right, one), { ...r1, zone: right }, "to another zone: it still was tiled");
eq(S.remember(r1, client({ floating: true }), right, one).tiled, true, "dragged away and snapped again: still tiled before");
const r2 = S.remember(undefined, client({ floating: true }), left, one);
eq(r2, { tiled: false, box: { x: 100, y: 120, width: 600, height: 400 }, monitor: "DP-1", zone: left }, "it was floating there");
eq(S.remember(r2, client(placed(left)), right, one).box, r2.box, "to another zone: the first place counts");
eq(S.remember(r2, client({ floating: true, at: [7, 8] }), right, one).box.x, 7, "moved by hand meanwhile: that place counts");
eq(S.remember(r2, client({}), right, one).tiled, true, "tiled by hand meanwhile");
const r3 = S.remember(undefined, client({ floating: true, at: [2020, 200], monitor: 1 }), left, two);
eq([r3.monitor, r3.box.x, r3.box.y], ["DP-2", 100, 200], "a place is kept from the corner of its monitor");
eq(S.remember(undefined, client({ floating: true, fullscreen: 1, at: [0, 0], size: [1920, 1080] }), left, one).box, null, "maximised: that is not its own size");
// A program that will not be as small as its zone is still in it.
const wide = { ...left, width: left.width + 300 }, r4 = { ...r2, reached: wide };
ok(S.inZone(r4, left, client(placed(wide))) && S.inZone(r2, left, client(placed(left))), "in the zone at the size it reached");
ok(!S.inZone(r2, left, client(placed(wide))), "made wider by hand: not in it any more");
ok(!S.inZone(r4, right, client(placed(wide))) && !S.inZone(undefined, right, client(placed(left))), "nor in another one");
eq(S.remember(r4, client(placed(wide)), right, one).box, r2.box, "and its first place is kept");
eq(S.remember(r4, client(placed(wide)), right, one).reached, undefined, "what it reached there is of no use here");

// ---- and where that is now ----
eq(S.origin(r2, [one, two], one, style), { rect: { x: 100, y: 120, width: 600, height: 400 }, monitor: "" }, "the same monitor");
eq(S.origin(r3, [one, two], one, style), { rect: { x: 2020, y: 200, width: 600, height: 400 }, monitor: "DP-2" }, "on the other monitor: go there first");
eq(S.origin(r3, [one, { ...two, x: -1280 }], one, style).rect.x, -1180, "that monitor stands elsewhere now");
eq(S.origin(r3, [one], one, style), { rect: { x: 100, y: 200, width: 600, height: 400 }, monitor: "" }, "it is unplugged: this one");
eq(list(S.origin({ ...r3, box: { x: 1800, y: -50, width: 3000, height: 400 } }, [one], one, style).rect), [0, 0, 1920, 400], "and wholly in sight");
eq(S.origin({ ...r2, box: { x: 1900, y: 100, width: 600, height: 400 } }, [mon({ width: 1280, height: 720 })], one, style).rect.x, 680, "a smaller mode by now");
eq(S.origin({ ...r2, box: { x: -300, y: 100, width: 600, height: 400 } }, [one], one, style).rect.x, -300, "half outside, as you left it");
eq(S.origin({ ...r2, box: null }, [one], one, style).rect, S.place("centre", hd, style), "place unknown: the middle");

// ---- does the window follow the pointer? ----
const from = { x: 300, y: 130 };
ok(S.carried(client({ at: [1700, 520] }), client({}), { x: 1900, y: 530 }, from), "it does");
ok(S.carried(client({ at: [1720, 500] }), client({}), { x: 1900, y: 530 }, from), "it sticks to an edge on the way");
ok(!S.carried(client({ at: [600, 300] }), client({}), { x: 1900, y: 530 }, from), "it was dropped on the way");
ok(!S.carried(client({ address: "0x1", at: [1700, 520] }), client({}), { x: 1900, y: 530 }, from) && !S.carried(null, client({}), from, from), "another window");

// ---- offering the rest ----
const quarters = S.layouts(hd, style)[4].zones, rect = z => S.place(z, hd, style);
eq(S.remaining(["left", "right"], "left", rect, []), ["right"], "the other half");
eq(S.remaining(quarters, "top-left", rect, [client(placed(rect("bottom-left")))]), ["top-right", "bottom-right"], "one is taken");
eq(S.remaining(quarters, "top-left", rect, [client({ ...placed(rect("bottom-left")), floating: false })]), ["top-right", "bottom-left", "bottom-right"], "a tiled window takes none");
eq(S.remaining(["full"], "full", rect, []), [], "nothing left");
const all = [client({}), client({ address: "0x1" }), client({ address: "0x2", workspace: { name: "2" } }), client({ address: "0x3", hidden: true }), client({ address: "0x4", pinned: true }),
             client({ address: "0x5", ...placed(right) }), client({ address: "0x6", mapped: false })];
eq(S.candidates(all, "1", ["0x55aa"], [right]), ["0x1"], "the other windows of this workspace that are not in a zone yet");

// ---- the tiles of those windows: as large as they can be, all in sight; only when they would be too small it scrolls ----
eq(S.grid(1, 540, 550), { columns: 1, width: 420, picture: 242, height: 286, scrolls: false }, "one window");
eq([S.grid(3, 540, 550).columns, S.grid(3, 1160, 400).columns, S.grid(2, 540, 230).columns, S.grid(4, 540, 550).columns], [2, 3, 2, 2], "columns");
for (const n of [1, 2, 3, 5, 9, 30]) for (const w of [160, 300, 545, 1160]) for (const h of [60, 230, 560, 1300]) {
    const g = S.grid(n, w, h), rows = Math.ceil(n / g.columns);
    ok(g.columns >= 1 && g.columns * g.width + (g.columns - 1) * 12 <= w && g.picture >= 60, `${n} in ${w}x${h} fit side by side`);
    eq(g.height, rows * (g.picture + 44) + (rows - 1) * 12, "their height");
    eq(g.scrolls, g.height > h, "scrolls when it must");
}
ok(S.grid(30, 545, 560).scrolls && !S.grid(4, 545, 560).scrolls, "thirty do not fit in a half, four do");

// ---- the commands ----
const w = 'window = "address:0x55aa"';
eq(S.snapCommand(client({}), { x: -10, y: 22, width: 931, height: 1036 }, ""),
   `function() hl.dispatch(hl.dsp.window.pseudo({ action = "disable", ${w} })); hl.dispatch(hl.dsp.window.float({ action = "enable", ${w} })); hl.dispatch(hl.dsp.window.resize({ x = 931, y = 1036, ${w} })); `
   + `hl.dispatch(hl.dsp.window.move({ x = -10, y = 22, ${w} })); hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", ${w} })) end`, "a tiled window: float, size, then place");
ok(!/float\(|pseudo/.test(S.snapCommand(client({ floating: true }), left, "")), "a floating one floats already");
ok(S.snapCommand(client({ fullscreen: 1 }), left, "").startsWith(`function() hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset", ${w} }))`), "out of maximised first");
ok(S.snapCommand(client({ fullscreen: 2 }), left, "").includes('mode = "fullscreen", action = "unset"'), "out of full screen first");
ok(S.snapCommand(client({ floating: true }), left, "DP-2").includes(`hl.dsp.window.move({ monitor = "DP-2", ${w} })`), "to the other monitor first");
eq(S.snapCommand(client({ address: '0x1" })os.exit()--' }), left, ""), "", "an address that is none is not sent");
ok(!S.snapCommand(client({ floating: true }), left, 'x" })--').includes("monitor"), "nor a strange monitor name");
const home = { rect: r2.box, monitor: "" };
eq(S.backCommand(client(placed(left)), null), `function() hl.dispatch(hl.dsp.window.float({ action = "disable", ${w} })) end`, "back to tiled");
eq(S.backCommand(client(placed(left)), home), `function() hl.dispatch(hl.dsp.window.resize({ x = 600, y = 400, ${w} })); hl.dispatch(hl.dsp.window.move({ x = 100, y = 120, ${w} })) end`, "back to where it floated");
ok(S.backCommand(client(placed(left)), { ...home, monitor: "DP-2" }).startsWith(`function() hl.dispatch(hl.dsp.window.move({ monitor = "DP-2", ${w} }))`), "to its monitor first");
eq(S.backCommand(client({}), null), "", "it is tiled already");
console.log("ok snap");
