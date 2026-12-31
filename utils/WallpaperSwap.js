// The decisions behind a change of wallpaper (modules/wallpaper/StillWallpaper.qml): which transition to play, and what
// to do next with the two layers. Tested by tests/wallpaper.test.mjs.
.pragma library

const moving = ["hexagons", "ascii", "circle", "pixels", "fade"];
const names = moving.concat("random", "none");

// The setting wallpaper.transition; anything unknown is the default.
function transition(name) { return names.indexOf(name) < 0 ? names[0] : name; }

// What really plays: nothing while animations are off, and the fade where shaders cannot be drawn.
// `drawn` is what "random" stands for this time.
function effect(name, software, animated, drawn) {
    const t = transition(name) === "random" ? drawn : transition(name);
    return !animated ? "none" : software && t !== "none" ? "fade" : t;
}

// For "random": any that moves, but not `last` again.
function another(last, random) {
    const others = moving.filter(n => n !== last);
    return others[Math.floor(random * others.length)];
}

// The answer of `hyprctl cursorpos -j`; null when it is not one.
function point(text) {
    let p = null;
    try { p = JSON.parse(text); } catch (e) { p = null; }
    return typeof p?.x === "number" && typeof p?.y === "number" ? { x: p.x, y: p.y } : null;
}

// Where the circle starts, in coordinates of `screen` ({ x, y, width, height }): under the pointer (desktop coordinates) when
// that is on this screen, else at the wallpaper button of its bar, else in the middle. Unknown ones are null.
function origin(screen, pointer, button) {
    if (pointer) {
        const x = pointer.x - screen.x, y = pointer.y - screen.y;
        if (x >= 0 && y >= 0 && x < screen.width && y < screen.height) return { x: x, y: y };
    }
    return button ?? { x: screen.width / 2, y: screen.height / 2 };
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
