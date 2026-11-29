// Turns the keybind section of a Hyprland variables.lua into a list for the cheat sheet.
// It reads lines like   kbWindowFullscreen = "SUPER + F",   or   kbNextWs = { "SUPER + mouse_down", "SUPER + Page_Down" },
// under section comments like   -- Window Actions
.pragma library

// "kbWindowBorderedFullscreen" -> "Window bordered fullscreen"
function title(name) {
    const words = name.replace(/^kb/, "").replace(/([a-z0-9])([A-Z])/g, "$1 $2").toLowerCase();
    return words.charAt(0).toUpperCase() + words.slice(1);
}

// "SUPER + ALT + F" -> ["Super", "Alt", "F"]
const names = { SUPER: "Super", SUPER_L: "Super", CTRL: "Ctrl", SHIFT: "Shift", ALT: "Alt", Minus: "-", Equal: "=", Comma: ",", Period: ".",
                Backslash: "\\", Space: "Space", Escape: "Esc", mouse_down: "Scroll down", mouse_up: "Scroll up", Page_Down: "PgDn", Page_Up: "PgUp",
                Delete: "Del", Backspace: "Backspace", Print: "PrtSc", TAB: "Tab", Left: "←", Right: "→", Up: "↑", Down: "↓" };
function caps(combo) { return combo.split("+").map(k => k.trim()).filter(k => k !== "").map(k => names[k] ?? k); }

function parse(text) {
    const lines = text.split("\n");
    const start = lines.findIndex(l => /KEYBINDS/.test(l));
    const out = [];
    let section = "Other";
    for (const line of lines.slice(start < 0 ? 0 : start)) {
        const head = line.match(/^\s*--\s+([A-Z][A-Za-z ]{2,40})\s*$/);                  // a short section heading
        if (head) { section = head[1].trim(); continue; }
        const m = line.match(/^\s*(kb[A-Za-z0-9]+)\s*=\s*(.+?),?\s*$/);
        if (!m) continue;
        const keys = [];
        const quoted = /"([^"]+)"/g;                          // (QML's JavaScript has no matchAll, so loop with exec)
        let q;
        while ((q = quoted.exec(m[2])) !== null) keys.push(q[1]);
        if (keys.length === 0) continue;
        if (section === "Other") continue;                  // bare modifiers before the first heading (the workspace number keys)
        out.push({ section: section, title: title(m[1]), combos: keys.map(caps) });
    }
    return out;
}
