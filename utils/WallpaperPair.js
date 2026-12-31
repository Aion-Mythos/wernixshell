// One wallpaper for light mode and one for dark, Settings > Wallpapers > Separate wallpapers for light and dark
// (services/Wallpapers.qml). A pair is { light, dark }, two paths; "" where that mode has none yet.
// Tested by tests/wallpaper-pair.test.mjs.
.pragma library

// The saved pair. Whatever is not usable in it counts as none.
function read(text) {
    let saved = null;
    try { saved = JSON.parse(text); } catch (e) { saved = null; }
    const path = mode => typeof saved?.[mode] === "string" ? saved[mode] : "";
    return { light: path("light"), dark: path("dark") };
}

// The pair with `path` for `mode`; the very same object when that changes nothing.
function keep(pair, mode, path) {
    return path === "" || pair[mode] === path ? pair : Object.assign({}, pair, { [mode]: path });
}

// The wallpaper to bring up now that `mode` is in use, "" when the present one stays.
function due(pair, mode, current) { return pair[mode] === current ? "" : pair[mode]; }

// The wallpaper to start with. `saved` is the one that was in use last; it belongs to the other mode when the mode changed
// meanwhile. Anything not in the pair was chosen by a script, and counts.
function first(pair, mode, saved) {
    const other = pair[mode === "light" ? "dark" : "light"];
    return pair[mode] !== "" && (saved === "" || saved === other) ? pair[mode] : saved;
}

// Whether a picture of the wallpaper folder was deleted. `files` is what is in that folder now.
function gone(path, dir, files) { return path !== "" && path.slice(0, path.lastIndexOf("/")) === dir && !files.includes(path); }

// The corner the next change starts from (0 top left, 1 top right, 2 bottom left, 3 bottom right): one of the three others.
function corner(now, random) { return (now + 1 + Math.floor(random * 3)) % 4; }
