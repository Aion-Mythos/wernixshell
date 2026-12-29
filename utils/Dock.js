// What the dock (modules/dock) holds, and which window a click goes to.
.pragma library

// Pinned apps in the order you pinned them, then the other running ones. `windows` is [{ appId, address }], the most
// recently used first; each item keeps that order.
function items(pins, windows) {
    const out = pins.map(id => ({ id, pinned: true, windows: [] }));
    // By address, so unpinned apps do not swap places when you change windows.
    for (const id of windows.slice().sort((a, b) => a.address.localeCompare(b.address)).map(w => w.appId))
        if (id !== "" && !out.some(i => i.id === id)) out.push({ id, pinned: false, windows: [] });
    for (const w of windows) out.find(i => i.id === w.appId)?.windows.push(w.address);
    return out;
}

// The window to focus: the most recent one, or, when the app already has the focus, the one after the focused window.
function next(addresses, active) {
    if (!addresses.includes(active)) return addresses[0] ?? "";
    const ring = addresses.slice().sort();
    return ring[(ring.indexOf(active) + 1) % ring.length];
}

// The pins with `id` moved `by` places (-1 is left), or unchanged at either end.
function move(pins, id, by) {
    const from = pins.indexOf(id), to = from + by;
    if (from < 0 || to < 0 || to >= pins.length) return pins;
    const out = pins.slice();
    out.splice(from, 1); out.splice(to, 0, id);
    return out;
}

function toggle(pins, id) { return pins.includes(id) ? pins.filter(p => p !== id) : [...pins, id]; }

// What to show of items(): running apps only if wanted, and nothing that has neither a window nor an installed app.
function shown(items, running, known) { return items.filter(i => (i.pinned || running) && (i.windows.length > 0 || !!known(i.id))); }
