.pragma library
// Screen modes and scales for Settings > Display. A monitor here is one entry of `hyprctl monitors -j`.

// The mode in use, in the same form as availableModes: "1920x1080@60.05Hz".
function currentMode(m) { return m.width + "x" + m.height + "@" + m.refreshRate.toFixed(2) + "Hz"; }

// "1920x1080@60.05Hz" -> "1920 × 1080, 60.05 Hz"
function modeLabel(mode) {
    const p = mode.match(/^(\d+)x(\d+)@([\d.]+)Hz$/);
    return p ? p[1] + " × " + p[2] + ", " + Number(p[3]) + " Hz" : mode;
}
function modes(m) {
    return [...new Set([currentMode(m), ...m.availableModes])].sort((a, b) => {
        const [aw, ah, ar] = a.match(/[\d.]+/g), [bw, bh, br] = b.match(/[\d.]+/g);
        return bw * bh - aw * ah || br - ar;
    });
}

// The slowest refresh rate at the resolution in use, not below 40 Hz (slower looks broken); "" when there is none lower.
function saverMode(m) {
    const current = currentMode(m), size = current.split("@")[0] + "@";
    const hz = mode => parseFloat(mode.split("@")[1]);
    const low = m.availableModes.filter(x => x.startsWith(size) && hz(x) >= 40).sort((a, b) => hz(a) - hz(b))[0];
    return low && hz(low) < hz(current) - 1 ? low : "";
}

// Hyprland only takes scales in steps of 1/120 that leave a whole number of pixels, and changes any other one.
// The smallest result offered is 960 × 540, so Settings itself still fits; 100% is always there.
function scales(width, height) {
    const out = [];
    for (let n = 90; n <= 360; n++)
        if (n === 120 || width * 120 % n === 0 && height * 120 % n === 0
            && Math.max(width, height) * 120 / n >= 960 && Math.min(width, height) * 120 / n >= 540) out.push(n / 120);
    return out;
}
// Hyprland reports 4/3 as 1.3333334, so scales are matched by the closest one.
function nearestScale(list, scale) { return list.reduce((a, b) => Math.abs(b - scale) < Math.abs(a - scale) ? b : a); }
function scalesFor(mode) { const p = mode.match(/\d+/g); return scales(+p[0], +p[1]); }

// The Hyprland call for one monitor, or "" when a value is not what we expect (shell.json can be edited by hand, and
// this text is run as Lua). The position is left out: Hyprland keeps its own and moves the neighbours along.
function lua(m, mode, scale) {
    if (!/^[\w.-]+$/.test(m.name) || !/^\d+x\d+@[\d.]+Hz$/.test(mode) || !(scale >= 0.5 && scale <= 3)) return "";
    return 'hl.monitor({ output = "' + m.name + '", mode = "' + mode.replace("Hz", "") + '", scale = ' + scale.toFixed(6)
        + ", transform = " + (m.transform | 0) + " })";
}
