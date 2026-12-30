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
