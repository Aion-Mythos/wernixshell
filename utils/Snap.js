.pragma library
// Snap layouts (modules/snap): where each zone of a monitor is, which one the pointer asks for while a window is dragged,
// moving through the picker, and the commands for Hyprland. All sizes are logical pixels, as in `hyprctl clients`.

// The zones, as parts of the monitor: [x, y, width, height]. The ids are also the words of `ipc call snap to <zone>`.
var zones = {
    "left":             { label: "Left half", unit: [0, 0, 1 / 2, 1] },
    "right":            { label: "Right half", unit: [1 / 2, 0, 1 / 2, 1] },
    "top":              { label: "Top half", unit: [0, 0, 1, 1 / 2] },
    "bottom":           { label: "Bottom half", unit: [0, 1 / 2, 1, 1 / 2] },
    "left-third":       { label: "Left third", unit: [0, 0, 1 / 3, 1] },
    "middle-third":     { label: "Middle third", unit: [1 / 3, 0, 1 / 3, 1] },
    "right-third":      { label: "Right third", unit: [2 / 3, 0, 1 / 3, 1] },
    "left-two-thirds":  { label: "Left two thirds", unit: [0, 0, 2 / 3, 1] },
    "right-two-thirds": { label: "Right two thirds", unit: [1 / 3, 0, 2 / 3, 1] },
    "top-third":        { label: "Top third", unit: [0, 0, 1, 1 / 3] },
    "middle-row":       { label: "Middle third", unit: [0, 1 / 3, 1, 1 / 3] },
    "bottom-third":     { label: "Bottom third", unit: [0, 2 / 3, 1, 1 / 3] },
    "top-two-thirds":   { label: "Top two thirds", unit: [0, 0, 1, 2 / 3] },
    "bottom-two-thirds": { label: "Bottom two thirds", unit: [0, 1 / 3, 1, 2 / 3] },
    "top-left":         { label: "Top left quarter", unit: [0, 0, 1 / 2, 1 / 2] },
    "top-right":        { label: "Top right quarter", unit: [1 / 2, 0, 1 / 2, 1 / 2] },
    "bottom-left":      { label: "Bottom left quarter", unit: [0, 1 / 2, 1 / 2, 1 / 2] },
    "bottom-right":     { label: "Bottom right quarter", unit: [1 / 2, 1 / 2, 1 / 2, 1 / 2] },
    "full":             { label: "Whole screen", unit: [0, 0, 1, 1] },
    "centre":           { label: "Centred", unit: [1 / 6, 1 / 12, 2 / 3, 5 / 6], loose: true }       // touches no edge and no neighbour
};
var ends = [{ id: "quarters", label: "Quarters", zones: ["top-left", "top-right", "bottom-left", "bottom-right"] },
            { id: "full", label: "Whole screen", zones: ["full"] },
            { id: "centre", label: "Centred", zones: ["centre"] }];
var wide = [{ id: "halves", label: "Halves", zones: ["left", "right"] },
            { id: "thirds", label: "Thirds", zones: ["left-third", "middle-third", "right-third"] },
            { id: "two-one", label: "Two thirds, one third", zones: ["left-two-thirds", "right-third"] },
            { id: "one-two", label: "One third, two thirds", zones: ["left-third", "right-two-thirds"] }].concat(ends);
var tall = [{ id: "halves", label: "Halves", zones: ["top", "bottom"] },
            { id: "thirds", label: "Thirds", zones: ["top-third", "middle-row", "bottom-third"] },
            { id: "two-one", label: "Two thirds, one third", zones: ["top-two-thirds", "bottom-third"] },
            { id: "one-two", label: "One third, two thirds", zones: ["top-third", "bottom-two-thirds"] }].concat(ends);
var SMALLEST = { width: 200, height: 120 };      // a zone below this is not offered
var EDGE = 12;                                   // how near an edge the pointer must be while dragging

// What someone may type for a zone; "" when there is none like it.
function zoneId(text) {
    const id = String(text).trim().toLowerCase().replace(/center/, "centre").replace(/[ _]+/g, "-");
    const known = { maximise: "full", maximize: "full", whole: "full" };
    const name = Object.prototype.hasOwnProperty.call(known, id) ? known[id] : id;
    return Object.prototype.hasOwnProperty.call(zones, name) ? name : "";
}

// ---------- the monitor ----------
// A monitor of `hyprctl monitors` in logical pixels. width and height there are those of the mode: not turned, not scaled.
function monitorBox(m) {
    const turned = (m.transform || 0) % 2 === 1, scale = m.scale > 0 ? m.scale : 1;
    return { x: m.x, y: m.y, width: Math.round((turned ? m.height : m.width) / scale), height: Math.round((turned ? m.width : m.height) / scale) };
}
// Without what the bar or the taskbar keeps free (left, top, right, bottom).
function area(m) {
    const b = monitorBox(m), r = m.reserved || [0, 0, 0, 0];
    return { x: b.x + r[0], y: b.y + r[1], width: b.width - r[0] - r[2], height: b.height - r[1] - r[3] };
}
function monitorAt(point, monitors) {
    return monitors.find(m => { const b = monitorBox(m); return point.x >= b.x && point.x < b.x + b.width && point.y >= b.y && point.y < b.y + b.height; }) || null;
}
// "5 6 7 8" (top, right, bottom, left) from `hyprctl getoption general:gaps_in`.
function gaps(text) {
    const n = String(text === undefined || text === null ? 0 : text).trim().split(/\s+/).map(v => Math.max(0, parseInt(v, 10) || 0)), one = n.length === 1;
    return { top: n[0], right: one ? n[0] : n[1] || 0, bottom: one ? n[0] : n[2] || 0, left: one ? n[0] : n[3] || 0 };
}

// ---------- the zones on it ----------
// Where a window goes: like a tiled one, the outer gap at the edges of the screen, the inner one on both sides of a border
// between two zones, and the window's border around it (Hyprland counts that outside the window).
// style: { inner, outer: { top, right, bottom, left }, border }
function place(id, space, style) {
    const zone = Object.prototype.hasOwnProperty.call(zones, id) ? zones[id] : null;
    if (!zone) return null;
    const o = style.outer, i = style.inner, b = style.border, u = zone.unit;
    const left = space.x + o.left, top = space.y + o.top, width = space.width - o.left - o.right, height = space.height - o.top - o.bottom;
    // Both neighbours round the same line the same way, so there is never a pixel between them, nor one too many.
    const x0 = Math.round(left + u[0] * width), x1 = Math.round(left + (u[0] + u[2]) * width);
    const y0 = Math.round(top + u[1] * height), y1 = Math.round(top + (u[1] + u[3]) * height);
    const inside = (at, gap) => zone.loose || at < 0.001 || at > 0.999 ? 0 : gap;
    const x = x0 + inside(u[0], i.left) + b, y = y0 + inside(u[1], i.top) + b;
    return { x, y, width: Math.max(20, x1 - inside(u[0] + u[2], i.right) - b - x), height: Math.max(20, y1 - inside(u[1] + u[3], i.bottom) - b - y) };
}
function fits(id, space, style) { const r = place(id, space, style); return r.width >= SMALLEST.width && r.height >= SMALLEST.height; }
function ordered(space) { return space.height > space.width ? [tall, wide] : [wide, tall]; }
// What the picker shows: rows in place of columns on a screen that is taller than wide, and nothing a window would be lost in.
function layouts(space, style) { return ordered(space)[0].filter(l => l.id === "full" || l.zones.every(z => fits(z, space, style))); }
// The layout a zone belongs to, for what goes beside it.
function layoutOf(id, space, style) { return [].concat(layouts(space, style), ordered(space)[1]).find(l => l.zones.includes(id)) || null; }

// ---------- choosing in the picker ----------
// The next one of `targets` ({ x, y }) in a direction, or the same one when there is none.
function step(targets, index, dx, dy) {
    const from = targets[index];
    let best = index, least = Infinity;
    if (from) targets.forEach((t, i) => {
        const along = (t.x - from.x) * dx + (t.y - from.y) * dy, across = Math.abs((t.x - from.x) * dy) + Math.abs((t.y - from.y) * dx);
        if (along > 0.01 && along + 3 * across < least) { least = along + 3 * across; best = i; }
    });
    return best;
}
// A number key: first the picture, then the zone in it. `card` is the picture chosen by a number before (-1: none),
// `counts` how many zones each has. { card, zone }; zone -1 waits for the second number. null: no such number.
function press(card, digit, counts) {
    if (card < 0) return digit >= 1 && digit <= counts.length ? { card: digit - 1, zone: counts[digit - 1] === 1 ? 0 : -1 } : null;
    return digit >= 1 && digit <= counts[card] ? { card, zone: digit - 1 } : null;
}

// ---------- dragging ----------
// The zone for the pointer at an edge of the monitor: halves at the sides, quarters in the corners, all of it at the top.
function dragZone(point, box) {
    const x = point.x - box.x, y = point.y - box.y;
    if (x < 0 || y < 0 || x >= box.width || y >= box.height) return "";
    const corner = Math.min(200, Math.round(Math.min(box.width, box.height) * 0.2));
    const atLeft = x < EDGE, atRight = x >= box.width - EDGE, atTop = y < EDGE, atBottom = y >= box.height - EDGE;
    if (!atLeft && !atRight && !atTop && !atBottom) return "";
    const side = x < corner ? "left" : x >= box.width - corner ? "right" : "", end = y < corner ? "top" : y >= box.height - corner ? "bottom" : "";
    if (side !== "" && end !== "") return end + "-" + side;
    return atLeft ? "left" : atRight ? "right" : atTop ? "full" : "";
}

// ---------- the windows ----------
function boxOf(client) { return { x: client.at[0], y: client.at[1], width: client.size[0], height: client.size[1] }; }
function same(rect, client) {
    const b = boxOf(client);
    return !!rect && ["x", "y", "width", "height"].every(k => Math.abs(rect[k] - b[k]) <= 2);
}
// What to go back to, kept per window:
//   tiled    it was not floating
//   box      where it floated, from the corner of its monitor; null when that is not known
//   monitor  the name of that monitor
//   zone     where it was put, and reached: the size it took there, when the program would not have that of the zone
// `old` is what was kept before, `on` the monitor the window is on.
function remember(old, client, rect, on) {
    if (!client.floating) return { tiled: true, box: null, monitor: on.name, zone: rect };
    if (old && (old.tiled || inZone(old, old.zone, client))) return { tiled: old.tiled, box: old.box, monitor: old.monitor, zone: rect };
    const b = boxOf(client), m = monitorBox(on);
    return { tiled: false, box: client.fullscreen > 0 ? null : { x: b.x - m.x, y: b.y - m.y, width: b.width, height: b.height }, monitor: on.name, zone: rect };
}
// Whether a window is in the zone at `rect`.
function inZone(kept, rect, client) {
    return same(rect, client) || !!kept && !!kept.reached && JSON.stringify(kept.zone) === JSON.stringify(rect) && same(kept.reached, client);
}
// Where a window that floated goes back to: { rect, monitor }, the monitor as in snapCommand(). `here` is the one it is on now.
// When its own is gone, or has become too small, it goes where it can be seen.
function origin(kept, monitors, here, style) {
    const own = monitors.find(m => m.name === kept.monitor), on = own || here, a = area(on), m = monitorBox(on);
    const monitor = own && own.name !== here.name ? own.name : "";
    if (!kept.box) return { rect: place("centre", a, style), monitor };
    const r = { x: m.x + kept.box.x, y: m.y + kept.box.y, width: kept.box.width, height: kept.box.height };
    const seen = r.x + r.width >= m.x + 60 && r.x <= m.x + m.width - 60 && r.y + r.height >= m.y + 60 && r.y <= m.y + m.height - 60;
    if (own && seen) return { rect: r, monitor };
    r.width = Math.min(r.width, a.width); r.height = Math.min(r.height, a.height);
    r.x = Math.max(a.x, Math.min(r.x, a.x + a.width - r.width)); r.y = Math.max(a.y, Math.min(r.y, a.y + a.height - r.height));
    return { rect: r, monitor };
}
// Whether a window still hangs on the pointer: it went as far as that did since the drag began (`was`, `from`), give or take
// what Hyprland's own sticking to edges does. Any key ends a drag in Hyprland, with the button still down.
function carried(now, was, point, from) {
    return !!now && now.address === was.address && Math.abs(now.at[0] - was.at[0] - point.x + from.x) <= 64 && Math.abs(now.at[1] - was.at[1] - point.y + from.y) <= 64;
}
// The zones of a layout that are still free. `rect(id)` gives the place of one.
function remaining(ids, taken, rect, clients) {
    return ids.filter(id => id !== taken && !clients.some(c => c.floating && same(rect(id), c)));
}
// The addresses of the windows to offer for them: on this workspace and not placed yet.
function candidates(clients, workspace, placed, rects) {
    return clients.filter(c => c.mapped !== false && !c.hidden && !c.pinned && c.workspace.name === workspace && !placed.includes(c.address)
                               && !(c.floating && rects.some(r => same(r, c)))).map(c => c.address);
}
// Tiles for `count` windows in a panel of this size: as many columns as make the pictures largest with all of them in sight.
// Where they would be too small to tell apart, the panel scrolls. 44 is what a tile has around its picture, 12 the gaps.
function grid(count, room, height) {
    const most = Math.max(1, Math.min(count, Math.floor((room + 12) / (170 + 12))));
    const tiles = (columns, limit) => {
        const width = Math.min(420, Math.floor((room - 12 * (columns - 1)) / columns)), rows = Math.ceil(count / columns);
        const picture = Math.max(60, Math.min(limit ? Math.floor((height + 12) / rows) - 12 - 44 : Infinity, Math.round((width - 16) * 0.6)));
        const all = rows * (picture + 44) + (rows - 1) * 12;
        return { columns, width, picture, height: all, scrolls: all > height };
    };
    let best = null;
    for (let c = 1; c <= most; c++) { const t = tiles(c, true); if (!t.scrolls && (!best || t.picture > best.picture)) best = t; }
    return best || tiles(most, false);
}

// ---------- the commands ----------
function valid(client) { return /^0x[0-9a-f]+$/.test(client.address); }
// One Lua function, so Hyprland does all of it at once and in this order.
function lua(steps) { return "function() " + steps.map(s => "hl.dispatch(hl.dsp.window." + s + ")").join("; ") + " end"; }
function sizeAndPlace(rect, w) {      // the size first: Hyprland resizes around the middle of a window
    return [`resize({ x = ${rect.width}, y = ${rect.height}, ${w} })`, `move({ x = ${rect.x}, y = ${rect.y}, ${w} })`];
}
// `monitor` is the name of the one to go to, "" when the window is there already.
function snapCommand(client, rect, monitor) {
    if (!valid(client)) return "";
    const w = `window = "address:${client.address}"`, steps = [];
    if (client.fullscreen > 0) steps.push(`fullscreen({ mode = "${client.fullscreen === 1 ? "maximized" : "fullscreen"}", action = "unset", ${w} })`);
    // A pseudotiled window would keep its own size, also while it floats.
    if (!client.floating) steps.push(`pseudo({ action = "disable", ${w} })`, `float({ action = "enable", ${w} })`);
    if (/^[A-Za-z0-9_.-]+$/.test(monitor)) steps.push(`move({ monitor = "${monitor}", ${w} })`);
    return lua(steps.concat(sizeAndPlace(rect, w), `alter_zorder({ mode = "top", ${w} })`));
}
// `to` is what origin() says, null for a window that was tiled.
function backCommand(client, to) {
    if (!valid(client) || !client.floating) return "";
    const w = `window = "address:${client.address}"`;
    if (!to) return lua([`float({ action = "disable", ${w} })`]);
    return lua((/^[A-Za-z0-9_.-]+$/.test(to.monitor) ? [`move({ monitor = "${to.monitor}", ${w} })`] : []).concat(sizeAndPlace(to.rect, w)));
}
