// The launcher's order: which apps are shown before you type, how typed matches are ranked, and how the arrow keys move.
.pragma library

// Favourites first (in the order you added them), then the apps you opened, most used first. Use is compared in steps
// (1, 2-3, 4-7, 8-15 ...) with the name inside a step, so the icons do not swap places after every launch.
function home(apps, favourites, counts, limit) {
    const step = a => Math.floor(Math.log2(counts[a.id]));
    const pinned = favourites.map(id => apps.find(a => a.id === id)).filter(a => a);
    const used = apps.filter(a => counts[a.id] > 0 && !favourites.includes(a.id))
        .sort((a, b) => step(b) - step(a) || a.name.localeCompare(b.name));
    return pinned.concat(used).slice(0, limit);
}

// 3 the whole name, 2 its start, 1 the start of a word in it, 0 none of those. `q` is lower case.
function quality(q, name) {
    const n = name.toLowerCase();
    return n === q ? 3 : n.startsWith(q) ? 2 : n.split(/[\s\-_.]+/).some(w => w.startsWith(q)) ? 1 : 0;
}

// How well a row fits, or -1. A row is { name, extras: [[text, weight]], count, favourite, running }. The name counts
// most (with `fuzzy`, letters in order), then the extra fields; use, favourite and running only settle close calls.
// A window row (`window: true`) is found by what its title contains: under any name match, over letters in order.
function score(query, row, fuzzy) {
    const q = query.toLowerCase(), level = quality(q, row.name), f = fuzzy(query, row.name);
    if (row.window) return q.length > 1 && row.name.toLowerCase().includes(q) ? 130 + 5 * level : -1;
    let s = -1;
    if (level > 0) s = 100 * (level + 1) + Math.max(0, Math.min(f, 20));
    else if (row.name.toLowerCase().includes(q)) s = 150;
    else {
        for (const [text, weight] of row.extras || [])
            if (text && q.length > 1 && text.toLowerCase().includes(q)) s = Math.max(s, weight);
        if (f >= 0) s = Math.max(s, 50 + Math.min(f, 40));
    }
    if (s < 0) return -1;
    const extra = Math.min(80, 12 * Math.log2(1 + (row.count || 0))) + (row.favourite ? 10 : 0) + (row.running ? 5 : 0);
    return s + (s < 100 ? extra / 4 : extra);
}

// The rows that fit, best first (equal scores by name, then key, because Qt's sort is not stable).
function rank(query, rows, fuzzy) {
    return rows.map(row => ({ row, s: score(query, row, fuzzy) })).filter(x => x.s >= 0)
        .sort((a, b) => b.s - a.s || a.row.name.localeCompare(b.row.name) || String(a.row.key).localeCompare(String(b.row.key)))
        .map(x => x.row);
}

// Arrow keys over grids stacked on each other. parts: [{ n: items, cols }]; the index runs through all of them.
function move(parts, index, dx, dy) {
    const list = parts.filter(p => p.n > 0);
    const total = list.reduce((sum, p) => sum + p.n, 0);
    if (!total) return 0;
    if (dx) return Math.max(0, Math.min(total - 1, index + dx));
    let s = 0, start = 0;
    while (s < list.length - 1 && index >= start + list[s].n) start += list[s++].n;
    const { n, cols } = list[s], off = index - start, col = off % cols;
    const row = Math.floor(off / cols), lastRow = Math.floor((n - 1) / cols);
    if (dy > 0) {
        if (row < lastRow) return start + Math.min(off + cols, n - 1);
        const next = list[s + 1];
        return next ? start + n + Math.min(Math.floor(col * next.cols / cols), next.n - 1) : index;
    }
    if (row > 0) return index - cols;
    const prev = list[s - 1];
    if (!prev) return index;
    const last = Math.floor((prev.n - 1) / prev.cols) * prev.cols;
    return start - prev.n + Math.min(last + Math.floor(col * prev.cols / cols), prev.n - 1);
}
