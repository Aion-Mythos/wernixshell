// Small colour helpers for user-typed colours. Hex is stored as "rrggbb" (no #) like the theme files.
.pragma library

// "#A1b2C3", "a1b2c3" or "#abc" -> "a1b2c3"; anything else -> "".
function normalize(text) {
    let t = String(text).trim().replace(/^#/, "").toLowerCase();
    if (/^[0-9a-f]{3}$/.test(t)) t = t.split("").map(c => c + c).join("");
    return /^[0-9a-f]{6}$/.test(t) ? t : "";
}

// How bright a colour looks, 0 (black) to 1 (white).
function luminance(hex) {
    const v = [0, 2, 4].map(i => parseInt(hex.slice(i, i + 2), 16) / 255)
        .map(c => c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4));
    return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2];
}

// Is dark text better than light text on this colour?
function wantsDarkText(hex) { return luminance(hex) > 0.4; }

// A short, file-name-safe id from a human name: "My Theme!" -> "my-theme".
function slug(name) { return String(name).toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "") || "theme"; }
