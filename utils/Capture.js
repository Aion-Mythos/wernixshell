.pragma library
// Text in and out of the capture programs (services/Capture.qml).

// Seconds as "0:07", "12:34" or "1:02:03".
function duration(seconds) {
    const two = n => String(n).padStart(2, "0");
    const h = Math.floor(seconds / 3600), m = Math.floor(seconds / 60) % 60, s = seconds % 60;
    return h > 0 ? h + ":" + two(m) + ":" + two(s) : m + ":" + two(s);
}

// "Screenshot 2026-12-24 22-15-03.png": sorts by date, and no ":" because Windows and FAT drives refuse it.
function fileName(kind, date, extension) {
    const two = n => String(n).padStart(2, "0");
    return kind + " " + [date.getFullYear(), two(date.getMonth() + 1), two(date.getDate())].join("-")
        + " " + [date.getHours(), date.getMinutes(), date.getSeconds()].map(two).join("-") + "." + extension;
}

// slurp's "x,y WxH" as what `grim -g` and `gpu-screen-recorder -w` take, or null. A click without a drag gives a few
// pixels at most, and nobody wants a picture of those.
function selection(text) {
    const m = text.trim().match(/^(-?\d+),(-?\d+) (\d+)x(\d+)$/);
    if (!m || m[3] < 5 || m[4] < 5) return null;
    return { grim: m[0], width: +m[3], height: +m[4], recorder: m[3] + "x" + m[4] + "+" + m[1] + "+" + m[2] };
}

// The windows you can see, one "x,y WxH" per line for slurp, from `hyprctl clients -j` and `hyprctl monitors -j`.
function windowBoxes(clients, monitors) {
    const boxes = [];
    for (const m of monitors) {
        const special = m.specialWorkspace.name;          // "" when none is open
        const turned = m.transform % 2 === 1;
        const right = m.x + Math.round((turned ? m.height : m.width) / m.scale), bottom = m.y + Math.round((turned ? m.width : m.height) / m.scale);
        const shown = clients.filter(c => c.mapped && !c.hidden && c.monitor === m.id && [m.activeWorkspace.name, special].includes(c.workspace.name));
        // slurp picks the smallest box under the pointer, so a window hidden behind a bigger one must not be offered.
        const covers = (top, c) => top !== c
            && (top.workspace.name === c.workspace.name ? top.fullscreen > 0 && !c.allowedOverFullscreen : top.workspace.name === special)
            && Math.abs(c.at[0] + c.size[0] / 2 - top.at[0] - top.size[0] / 2) < top.size[0] / 2
            && Math.abs(c.at[1] + c.size[1] / 2 - top.at[1] - top.size[1] / 2) < top.size[1] / 2;
        for (const c of shown.filter(c => !shown.some(top => covers(top, c)))) {
            // Only the part on this monitor: a scrolling layout lets windows hang over the edge.
            const x = Math.max(c.at[0], m.x), y = Math.max(c.at[1], m.y);
            const w = Math.min(c.at[0] + c.size[0], right) - x, h = Math.min(c.at[1] + c.size[1], bottom) - y;
            if (w > 0 && h > 0) boxes.push(x + "," + y + " " + w + "x" + h);
        }
    }
    return boxes.join("\n");
}

// How many milliseconds Hyprland still draws a layer (our menu, slurp's shade) after it closed, from `hyprctl animations -j`.
function fadeOut(json) {
    try {
        const all = JSON.parse(json)[0];
        const time = chain => {                           // an animation that is not set follows the next one in the chain
            const a = chain.map(name => all.find(a => a.name === name)).find(a => a?.overridden);
            return a?.enabled ? a.speed * 100 : 0;
        };
        return Math.min(1000, Math.max(time(["layersOut", "layers", "global"]), time(["fadeLayersOut", "fadeLayers", "fade", "global"])));
    } catch (e) { return 500; }
}

// hyprpicker's answer as "#rrggbb", or "" when nothing was picked.
function colour(text) { return (text.match(/#[0-9a-f]{6}\b/i) ?? [""])[0].toLowerCase(); }
