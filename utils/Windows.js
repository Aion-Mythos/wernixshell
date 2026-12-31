.pragma library
// The window switcher and the window previews (modules/windows): which windows, in what order, and how big their tiles are.

// Whether a window from `hyprctl clients` can be gone to. A hidden one is swallowed by its child, unless it is a tab of
// a window group. Nothing known yet (it just opened) counts as yes.
function switchable(client) { return client?.mapped !== false && (!client?.hidden || (client.grouped?.length ?? 0) > 0); }

// The addresses with `address` in front: the one that got the focus last.
function focused(recent, address) {
    return address === "" || recent[0] === address ? recent : [address, ...recent.filter(a => a !== address)];
}

// Most recently used first. `recent` are the addresses seen getting the focus; the others follow in Hyprland's own order
// (`history`: 0 is the last one, -1 or nothing is a window that never had the focus).
function order(windows, recent) {
    const rank = w => { const i = recent.indexOf(w.address); return i >= 0 ? i : recent.length + (w.history >= 0 ? w.history : 1e6); };
    return windows.map((w, i) => ({ w, i, r: rank(w) })).sort((a, b) => a.r - b.r || a.i - b.i).map(x => x.w);
}

// Which one is selected on opening. `current` says that the first window is the one you are on.
function start(count, current, back) { return count === 0 ? -1 : back ? count - 1 : current && count > 1 ? 1 : 0; }

function step(index, by, count) { return count === 0 ? -1 : ((index + by) % count + count) % count; }

// The selection after the list changed: the same window, or the one that took its place.
function selectedAfter(addresses, selected, index) {
    const i = addresses.indexOf(selected);
    return i >= 0 ? i : Math.min(index, addresses.length - 1);
}

// The size of a row of pictures, from the shapes (width / height) of the windows: as high as `max`, lower until the row
// fits in `room`, but never under `min` (then the row scrolls). Each tile is `pad` wider than its picture, which is at
// least `minWidth` wide, so its title can be read.
function fit(shapes, opts) {
    const ratios = shapes.map(s => s > 0 ? Math.min(2.2, s) : 16 / 9);
    const at = height => {
        const widths = ratios.map(r => Math.max(opts.minWidth, Math.round(r * height)));
        return { height, widths, total: widths.reduce((sum, w) => sum + w + opts.pad, 0) + opts.gap * Math.max(0, widths.length - 1) };
    };
    let best = at(opts.max);
    for (let h = opts.max - 1; best.total > opts.room && h >= opts.min; h--) best = at(h);
    return best;
}
