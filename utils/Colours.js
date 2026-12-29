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

// Depth: background < panel < tile < raised, in OKLab lightness, so it holds for every theme (files often give these the
// same value, or order them differently). Only lightness moves; each level keeps the hue of the theme's own colour.
// In light themes "top" (hover, tracks, off switches) is darker than the panel instead: there is no room above white.
function ladder(t, dark) {
    if (!t.background) return {};          // theme files not read yet
    const bg = lightness(t.background);
    // Dark: a near-black panel is lifted off the background; an already lifted theme keeps its own colour for the panel
    // and gets a darker background instead. The very palest of those take smaller steps, so their soft text stays readable.
    const k = dark && bg > 0.28 ? 0.8 : 1;
    const p = dark ? Math.max(bg, 0.215) : Math.min(bg - 0.02, 0.92);
    const tile = p + (dark ? 0.06 * k : 0.035);
    const line = lightness(t.outlineVariant);
    return {
        background: atLightness(t.background, p - (dark ? 0.045 : 0.035)),
        panel: atLightness(t.background, p),
        surface: atLightness(t.surfaceContainer, tile),
        surfaceHigh: atLightness(t.surfaceContainerHigh, p + (dark ? 0.11 * k : 0.065)),
        surfaceTop: atLightness(t.surfaceContainerHighest, p + (dark ? 0.155 * k : -0.05)),
        outline: atLightness(t.outlineVariant, dark ? Math.max(line, tile + 0.08) : Math.min(line, tile - 0.1))
    };
}

// OKLab (https://bottosson.github.io/posts/oklab/), for hex without "#".
function oklab(hex) {
    const [r, g, b] = [0, 2, 4].map(i => parseInt(hex.substr(i, 2), 16) / 255).map(v => v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4));
    const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b), m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b),
          s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    return [0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s];
}
function lightness(hex) { return oklab(hex)[0]; }
function atLightness(hex, L) {
    const [, a, b] = oklab(hex);
    const l = Math.pow(L + 0.3963377774 * a + 0.2158037573 * b, 3), m = Math.pow(L - 0.1055613458 * a - 0.0638541728 * b, 3),
          s = Math.pow(L - 0.0894841775 * a - 1.291485548 * b, 3);
    return [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s]
        .map(v => v <= 0.0031308 ? 12.92 * v : 1.055 * Math.pow(v, 1 / 2.4) - 0.055)
        .map(v => ("0" + Math.round(Math.min(1, Math.max(0, v)) * 255).toString(16)).slice(-2)).join("");
}
