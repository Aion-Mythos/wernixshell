// Converts matugen's JSON colours (matugen 4: { on_surface: { default: { color: "#aabbcc" } } }, older: plain "#aabbcc")
// into our token format
// ({ onSurface: "aabbcc", ... }): camelCase keys, hex without '#'.
.pragma library

function fromMatugen(colors) {
    const out = {};
    for (const key in colors) {
        const v = colors[key];
        const hex = typeof v === "string" ? v : (v.default ?? v.dark).color;   // "default" = the mode we asked for with -m
        out[key.replace(/_([a-z])/g, (m, ch) => ch.toUpperCase())] = hex.replace("#", "");
    }
    return out;
}
