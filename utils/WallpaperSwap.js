// The decisions behind a change of wallpaper (modules/wallpaper/StillWallpaper.qml): which transition to play, and what
// to do next with the two layers. Tested by tests/wallpaper.test.mjs.
.pragma library

const names = ["hexagons", "ascii", "fade", "none"];

// The setting wallpaper.transition; anything unknown is the default.
function transition(name) { return names.indexOf(name) < 0 ? names[0] : name; }

// What really plays: nothing while animations are off, and the fade where shaders cannot be drawn.
function effect(name, software, animated) {
    const t = transition(name);
    return !animated ? "none" : software && t !== "none" ? "fade" : t;
}

// The next step. `front` is the picture on screen, `back` the one in the hidden layer (or coming in, while `running`),
// `wanted` the last one asked for. `fresh`: it was asked for just now, so a picture that failed before is tried again.
//   "load"   put `wanted` in the hidden layer      "start"  begin the transition to the hidden layer
//   "show"   swap at once: nothing was on screen   "hurry"  finish the running transition quickly, a newer one waits
//   "wait"   nothing to do now
function next(s) {
    if (s.running) return s.wanted === s.back ? "wait" : "hurry";
    if (s.wanted === "" || s.wanted === s.front) return "wait";
    if (s.back !== s.wanted || (s.failed && s.fresh)) return "load";
    return !s.ready ? "wait" : s.front === "" ? "show" : "start";
}
