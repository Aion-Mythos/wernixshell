// Reads the colours made by exts: { on_surface: "#aabbcc", ... } becomes our token format { onSurface: "aabbcc", ... }
// (camelCase keys, hex without '#').
.pragma library

function fromExts(colors) {
    const out = {};
    for (const key in colors) out[key.replace(/_([a-z])/g, (m, ch) => ch.toUpperCase())] = colors[key].replace("#", "");
    return out;
}

// The "#rrggbb" with the widest gap between its strongest and weakest channel; the first one wins a tie.
function mostVivid(hexes) {
    const chroma = hex => { const c = [1, 3, 5].map(i => parseInt(hex.slice(i, i + 2), 16)); return Math.max(...c) - Math.min(...c); };
    return hexes.reduce((a, b) => chroma(b) > chroma(a) ? b : a);
}
