.pragma library
// Where things go in the workspace overview (modules/overview).

// The workspaces to show: 1 to 5 as in the bar, any higher or named one in use, then the special ones. `list` is
// [{ id, name }]; named workspaces have a negative id, like special ones.
function workspaces(list) {
    const special = w => w.name.startsWith("special:");
    const numbers = [...new Set([1, 2, 3, 4, 5, ...list.filter(w => w.id > 0).map(w => w.id)])].sort((a, b) => a - b);
    const byName = (a, b) => a.name < b.name ? -1 : 1;
    return [...numbers.map(id => ({ name: list.find(w => w.id === id)?.name ?? String(id), id, special: false })),
            ...list.filter(w => w.id <= 0 && !special(w)).sort(byName).map(w => ({ name: w.name, id: w.id, special: false })),
            ...list.filter(special).sort(byName).map(w => ({ name: w.name, id: w.id, special: true }))];
}

// What Hyprland calls the workspace in a dispatcher: its number, or its name.
function target(ws) { return ws.special ? ws.name : ws.id > 0 ? String(ws.id) : "name:" + ws.name; }

// The number of columns that gives `count` cards of shape `aspect` (width / height) the most room, and the card's size.
// `extra` is the height each card needs for its name.
function grid(count, width, height, aspect, gap, extra) {
    let best = { columns: 1, w: 0, h: 0 };
    for (let columns = 1; columns <= count; columns++) {
        const rows = Math.ceil(count / columns);
        const w = Math.floor(Math.min((width - gap * (columns - 1)) / columns, ((height - gap * (rows - 1)) / rows - extra) * aspect));
        if (w > best.w) best = { columns, w, h: Math.round(w / aspect) };
    }
    return best;
}

// A window (from `hyprctl clients`) on a card of w x h, or null when it can't be seen. `monitor` is its monitor as
// { x, y, width, height, scale, transform }. Windows may hang over the edge; at least a grabbable part stays on the card.
function place(client, monitor, w, h) {
    if (!client?.at || !client.size || client.mapped === false || client.hidden) return null;
    const turned = monitor.transform % 2 === 1;
    const k = Math.min(w / ((turned ? monitor.height : monitor.width) / monitor.scale), h / ((turned ? monitor.width : monitor.height) / monitor.scale));
    const width = Math.max(24, client.size[0] * k), height = Math.max(18, client.size[1] * k);
    return { x: Math.max(0, Math.min(w - 24, (client.at[0] - monitor.x) * k)), y: Math.max(0, Math.min(h - 18, (client.at[1] - monitor.y) * k)), w: width, h: height };
}
