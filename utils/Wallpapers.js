// Stepping through the wallpaper folder (services/Wallpapers.qml, modules/bar/WallpaperButton.qml).
.pragma library

function isVideo(path) { return /\.(mp4|webm|mkv)$/i.test(path); }

// The file `by` places after `current` in `list` (before it when negative), going round at the ends. From a file that is
// not in the list it starts at the end you come from. "" when the list is empty.
function along(list, current, by) {
    const n = list.length;
    if (n === 0) return "";
    const at = list.indexOf(current);
    const to = at >= 0 ? at + by : by > 0 ? by - 1 : by;
    return list[(to % n + n) % n];
}

// The same among the files of the same kind: from a picture to a picture, from a video to a video.
function step(files, current, by) { return along(files.filter(f => isVideo(f) === isVideo(current)), current, by); }

// The wheel. One notch is 120, and a touchpad sends many small parts of one, so what is short of a notch is kept in
// `left` for the next event. Turning the other way starts anew. Down (negative) is the next one.
function turn(left, delta) {
    const total = left * delta < 0 ? delta : left + delta;
    const notches = Math.trunc(total / 120);
    return { steps: notches === 0 ? 0 : -notches, left: total - notches * 120 };
}

// ---------- search and favourites (modules/wallpaper/Picker.qml, modules/settings/WallpaperGrid.qml) ----------
// "/w/forest-lake.jpg" -> "forest-lake"
function label(path) { return path.slice(path.lastIndexOf("/") + 1).replace(/(.)\.[^.]*$/, "$1"); }

// The files whose name matches every word of `query`, the best first; the list itself when nothing is typed. `score` is the
// one of utils/Fuzzy.js.
function matching(files, query, score) {
    const words = query.split(/\s+/).filter(w => w !== "");
    if (words.length === 0) return files;
    return files.map((path, i) => {
        const each = words.map(w => score(w, label(path)));
        return { path: path, i: i, score: each.includes(-1) ? -1 : each.reduce((a, b) => a + b, 0) };
    }).filter(f => f.score !== -1).sort((a, b) => b.score - a.score || a.i - b.i).map(f => f.path);
}

// The saved favourites, a list of paths. One whose file is gone stays in it: the file may come back.
function readList(text) {
    let saved = null;
    try { saved = JSON.parse(text); } catch (e) { saved = null; }
    return Array.isArray(saved) ? saved.filter((p, i) => typeof p === "string" && p.startsWith("/") && saved.indexOf(p) === i) : [];
}
function toggled(list, path) { return list.includes(path) ? list.filter(p => p !== path) : list.concat(path); }

// What the timer and Random choose from: the favourites when only those are wanted, and all as long as there are none.
function pool(files, favourites, only) {
    const some = only ? files.filter(f => favourites.includes(f)) : [];
    return some.length ? some : files;
}

// A random one of `list` that is not `now`, and not one of `taken` either (what the other screens show) if that can be. "" when
// there is no other.
function draw(list, now, taken, random) {
    const others = list.filter(f => f !== now), free = others.filter(f => !taken.includes(f));
    const from = free.length ? free : others;
    return from.length ? from[Math.floor(random * from.length)] : "";
}
