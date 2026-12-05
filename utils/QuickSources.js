// The sources Quick searches, in their default order. `filter: false` marks the ones that are not worth a filter chip.
// The order and which are on live in Settings (quick.sources).
.pragma library

const all = [
    { id: "calc",      name: "Calculator",         icon: "calculate",     about: "Maths and unit conversions: 12*7, 5 km in mi, 70f to c", filter: false },
    { id: "apps",      name: "Apps",               icon: "apps",          about: "Installed applications", filter: true },
    { id: "windows",   name: "Open windows",       icon: "select_window", about: "Switch to a window that is already open", filter: true },
    { id: "files",     name: "Files and folders",  icon: "folder",        about: "Found by the wernixd daemon", filter: true },
    { id: "settings",  name: "Settings",           icon: "settings",      about: "Settings pages and options", filter: true },
    { id: "clipboard", name: "Clipboard history",  icon: "content_paste", about: "Things you copied", filter: true },
    { id: "commands",  name: "Commands",           icon: "terminal",      about: "Type > then a command to run it in a terminal", filter: false },
    { id: "web",       name: "Web search",         icon: "travel_explore", about: "Search the web for what you typed", filter: false },
    { id: "emoji",     name: "Emoji",              icon: "mood",          about: "Type : then a name", filter: true }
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
// For "auto" a small shell snippet picks the first terminal that is installed.
function terminalCommand(setting, script) {
    const keep = script + '; printf "\\n[done, press Enter to close] "; read _';
    if (setting === "" || setting === "auto") {
        const pick = terminals.map(t => 'command -v ' + t.bin + ' >/dev/null 2>&1 && exec ' + t.bin + ' ' + t.args.join(" ") + ' sh -c "$1"').join("; ");
        return ["sh", "-c", '[ -n "$TERMINAL" ] && command -v "$TERMINAL" >/dev/null 2>&1 && exec "$TERMINAL" -e sh -c "$1"; ' + pick, "sh", keep];
    }
    const words = setting.trim().split(/\s+/);
    const known = terminals.find(t => t.bin === words[0]);
    const extra = words.length === 1 ? (known ? known.args : ["-e"]) : [];
    return [...words, ...extra, "sh", "-c", keep];
}
