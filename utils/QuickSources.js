// The sources Quick searches. There is no Apps source on purpose: apps belong to the launcher (tap Super). Which sources are
// on lives in Settings (quick.sources); the order they are listed in here only breaks exact ties (see QuickRank.js).
// `prefix` is the character that restricts Quick to that source, if it has one.
.pragma library

const all = [
    { id: "calc",      name: "Calculator and units", icon: "calculate",      about: "Maths and conversions, no prefix needed: 12*7, 20% of 150, 5 km in mi, 70f to c" },
    { id: "planner",   name: "Timers and tasks",     icon: "timer",          about: "timer 10m tea, todo buy milk, focus; finds your open tasks too" },
    { id: "projects",  name: "Projects",             icon: "folder",         about: "Your git projects: Enter opens a terminal there (folders: Timers & work)" },
    { id: "windows",   name: "Open windows",         icon: "select_window",  about: "Switch to or close a window that is already open" },
    { id: "files",     name: "Files and folders",    icon: "folder",         about: "Found by the wernixd daemon" },
    { id: "settings",  name: "Settings",             icon: "settings",       about: "Settings pages and options" },
    { id: "clipboard", name: "Clipboard history",    icon: "content_paste",  about: "Things you copied (needs cliphist)" },
    { id: "commands",  name: "Commands",             icon: "terminal",       about: "Type > then a command to run it in a terminal", prefix: ">" },
    { id: "web",       name: "Web search",           icon: "travel_explore", about: "The last row is always a web search; ? searches only the web", prefix: "?" },
    { id: "emoji",     name: "Emoji",                icon: "mood",           about: "Type : then a name", prefix: ":" }
];

function byId(id) { return all.find(s => s.id === id) ?? null; }
function defaults() { return all.map(s => s.id); }

// The web search engines. %s is replaced by the (encoded) text.
const engines = [
    { value: "duckduckgo", label: "DuckDuckGo", url: "https://duckduckgo.com/?q=%s" },
    { value: "google",     label: "Google",     url: "https://www.google.com/search?q=%s" },
    { value: "brave",      label: "Brave Search", url: "https://search.brave.com/search?q=%s" },
    { value: "startpage",  label: "Startpage",  url: "https://www.startpage.com/do/search?q=%s" },
    { value: "bing",       label: "Bing",       url: "https://www.bing.com/search?q=%s" },
    { value: "wikipedia",  label: "Wikipedia",  url: "https://en.wikipedia.org/w/index.php?search=%s" },
    { value: "custom",     label: "Custom address", url: "" }
];
function engineUrl(engine, custom) {
    const e = engines.find(x => x.value === engine);
    const url = e && e.value !== "custom" ? e.url : (custom || engines[0].url);
    return url.includes("%s") ? url : url + "%s";
}
function engineName(engine) { return engines.find(x => x.value === engine)?.label ?? "the web"; }
function searchUrl(engine, custom, text) { return engineUrl(engine, custom).replace("%s", encodeURIComponent(text)); }

// The terminals Quick knows how to talk to: the part before the command. Anything else gets "-e".
const terminals = [
    { bin: "kitty", args: [] },
    { bin: "foot", args: [] },
    { bin: "ghostty", args: ["-e"] },
    { bin: "alacritty", args: ["-e"] },
    { bin: "wezterm", args: ["start", "--"] },
    { bin: "konsole", args: ["-e"] },
    { bin: "gnome-terminal", args: ["--"] },
    { bin: "xfce4-terminal", args: ["-x"] },
    { bin: "xterm", args: ["-e"] }
];
// The command (an array) that runs `script` in a terminal. `setting` is "auto" or something like "kitty" / "alacritty -e".
// For "auto" a small shell snippet picks the first terminal that is installed. `hold` keeps it open until you press Enter.
function terminalCommand(setting, script, hold = true) {
    const keep = hold ? script + '; printf "\\n[done, press Enter to close] "; read _' : script;
    if (setting === "" || setting === "auto") {
        const pick = terminals.map(t => 'command -v ' + t.bin + ' >/dev/null 2>&1 && exec ' + t.bin + ' ' + t.args.join(" ") + ' sh -c "$1"').join("; ");
        return ["sh", "-c", '[ -n "$TERMINAL" ] && command -v "$TERMINAL" >/dev/null 2>&1 && exec "$TERMINAL" -e sh -c "$1"; ' + pick, "sh", keep];
    }
    const words = setting.trim().split(/\s+/);
    const known = terminals.find(t => t.bin === words[0]);
    const extra = words.length === 1 ? (known ? known.args : ["-e"]) : [];
    return [...words, ...extra, "sh", "-c", keep];
}
// The same for an app's own command (an array, passed on exactly as it is); the terminal closes with the app.
function terminalApp(setting, command) {
    return terminalCommand(setting, "exec " + command.map(a => "'" + a.replace(/'/g, "'\\''") + "'").join(" "), false);
}
