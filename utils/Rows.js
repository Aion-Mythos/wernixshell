// Lays launcher results out in rows so one scrolling list can show headers, a grid and a plain list.
//   sections: [{ title, items }]   columns: 1 for a list, more for a grid
// Returns { rows, items }. `rows` are { type: "header", title } or { type: "items", cells: [{ item, index }] },
// `items` is every item in order; `index` is the position in that flat list (what the selection uses).
.pragma library

function build(sections, columns) {
    const rows = [], items = [];
    for (const s of sections) {
        if (!s.items.length) continue;
        if (s.title) rows.push({ type: "header", title: s.title });
        for (let i = 0; i < s.items.length; i += columns) {
            const cells = s.items.slice(i, i + columns).map((item, k) => ({ item, index: 0 }));        // the real position is filled in below
            rows.push({ type: "items", cells });
        }
        s.items.forEach(item => items.push(item));
    }
    // Number the cells in reading order.
    let flat = 0;
    for (const r of rows) if (r.type === "items") for (const c of r.cells) c.index = flat++;
    return { rows, items };
}

// Up/Down: the item in the neighbouring item-row, same column (or the last one if that row is shorter).
// Returns the new flat index, or the same one at the top/bottom. `dir` is -1 (up) or +1 (down).
function vertical(rows, current, dir) {
    let r = rows.findIndex(row => row.type === "items" && row.cells.some(c => c.index === current));
    if (r < 0) return current;
    const col = rows[r].cells.findIndex(c => c.index === current);
    for (r += dir; r >= 0 && r < rows.length; r += dir)
        if (rows[r].type === "items") return rows[r].cells[Math.min(col, rows[r].cells.length - 1)].index;
    return current;
}

// The row index that holds a flat item index (to scroll it into view).
function rowOf(rows, index) {
    return rows.findIndex(row => row.type === "items" && row.cells.some(c => c.index === index));
}
