// Turns the keybind section of a Hyprland variables.lua into a list for the cheat sheet.
// It reads lines like   kbWindowFullscreen = "SUPER + F",   or   kbNextWs = { "SUPER + mouse_down", "SUPER + Page_Down" },
// under section comments like   -- Window Actions
.pragma library

// Short words in the variable names, and what they say in plain English.
const WORDS = { ws: "workspace", win: "window", prev: "previous", pip: "picture-in-picture", notifs: "notifications",
                del: "delete", silent: "without switching" };

// Names whose words in order do not read well.
const TITLES = {
    kbWindowCycleNext: "Next window", kbWindowCyclePrev: "Previous window", kbWindowGroupCycleNext: "Next window in the group", kbWindowGroupCyclePrev: "Previous window in the group",
    kbUngroup: "Take the window out of its group", kbToggleGroup: "Make or undo a window group", kbGroupLockActive: "Lock the window group",
    kbWindowDecreaseWidth: "Make the window narrower", kbWindowIncreaseWidth: "Make the window wider", kbWindowDecreaseHeight: "Make the window shorter", kbWindowIncreaseHeight: "Make the window taller",
    kbResizeWindow: "Resize the window", kbCenterWindow: "Centre the window", kbNormalizeWindow: "Window back to its normal size", kbWindowPip: "Picture-in-picture", kbPinWindow: "Keep the window on every workspace",
    kbWindowFullscreen: "Full screen", kbWindowBorderedFullscreen: "Full screen with a border", kbToggleWindowFloating: "Float the window, or tile it again", kbCloseWindow: "Close the window",
    kbMediaToggle: "Play or pause", kbMediaNext: "Next song", kbMediaPrev: "Previous song", kbMediaStop: "Stop the music", kbVolumeMute: "Mute",
    kbTodoWs: "Tasks workspace", kbColorPicker: "Pick a colour", kbSession: "Session menu", kbShowPanels: "Dashboard", kbClipboardDel: "Delete from the clipboard", kbClipboardPasteLatest: "Paste the latest copy"
};

// "kbMoveWinToWsSpecial" -> "Move the window to the special workspace", "kbPrevWs" -> "Previous workspace".
// Words it does not know stay as they are: "kbFooBar" -> "Foo bar".
function title(name) {
    if (TITLES[name]) return TITLES[name];
    const words = name.replace(/^kb/, "").replace(/([a-z0-9])([A-Z])/g, "$1 $2").toLowerCase().split(" ");
    let s = words.map(w => WORDS[w] ?? w).join(" ");
    s = s.replace(/^move window/, "move the window")
         .replace(/\b(to|from) workspace special\b/, "$1 the special workspace")
         .replace(/\bworkspace (next|previous)\b/, "the $1 workspace");
    return s.charAt(0).toUpperCase() + s.slice(1);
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

// Does an entry match the search? Every typed word must start a word of the section, the title or the keys ("super f").
function matches(entry, query) {
    const hay = (entry.section + " " + entry.title + " " + entry.combos.map(c => c.join(" ")).join(" ")).toLowerCase().split(/[\s+]+/);
    return query.toLowerCase().split(/[\s+]+/).filter(t => t !== "").every(t => hay.some(h => h.startsWith(t)));
}

// Spreads the groups over n columns; each group goes to the shortest column so the columns end at similar heights.
function columns(groups, n) {
    const out = [], load = [];
    for (let i = 0; i < n; i++) { out.push([]); load.push(0); }
    for (const g of groups) {
        let k = 0;
        for (let i = 1; i < n; i++) if (load[i] < load[k]) k = i;
        out[k].push(g);
        load[k] += g.items.length + 2;                     // a heading counts as two rows
    }
    return out;
}
