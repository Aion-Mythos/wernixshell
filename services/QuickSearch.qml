// What Quick shows for the text you typed. find(query) returns one ranked list of results (every source, best match first)
// and perform() does the work when you pick one. (Keep braces out of this header: Quickshell stops looking for "pragma Singleton" at the first one.)
//
// A result is a plain object: key, source, title, sub (one dim line), hl (matched character ranges), rel (0..1 relevance, see
// utils/QuickRank.js), one of glyph / emoji / iconName for the picture at the left, primary (the id of what Enter does) and
// actions (the small icon buttons of the selected row: id, label, icon). `first` pins a row on top, `fallback` puts it last.
// Prefixes narrow Quick to one source: > commands, ? web, : emoji. Calculator and unit conversions need no prefix.
// There is no Apps source: apps belong to the launcher. The one use of the app list is the "Open with..." picker.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config
import "../utils/QuickCalc.js" as QuickCalc
import "../utils/Convert.js" as Convert
import "../utils/Emoji.js" as Emoji
import "../utils/QuickMatch.js" as Match
import "../utils/QuickRank.js" as Rank
import "../utils/QuickSources.js" as Sources

Singleton {
    id: quick

    readonly property string home: Paths.home

    // Called once per keystroke (not from a binding): starts the asynchronous file search.
    function prepare(query) {
        const parsed = Rank.parseMode(query);
        const wantFiles = Settings.quick.on("files") && parsed.mode === "all" && parsed.text !== "" && !QuickState.openWith;
        Wernixd.search(wantFiles ? parsed.text : "");
    }

    // The ranked results for what is typed: { mode, text, items }. `mode` is "all", "commands", "web" or "emoji".
    function find(query) {
        const { mode, text } = Rank.parseMode(query);
        if (QuickState.openWith) return { mode: "openwith", text: query.trim(), items: openWithItems(query.trim()) };
        let items = [];
        if (mode === "commands") { if (Settings.quick.on("commands")) items = commandItems(text); }
        else if (mode === "emoji") { if (Settings.quick.on("emoji")) items = emojiItems(text); }
        else if (mode === "web") { if (Settings.quick.on("web")) items = text === "" ? [inert("Type what to search the web for", "travel_explore")] : webItems(text); }
        else if (text !== "") {
            if (Settings.quick.on("calc")) items.push(...calcItems(text));
            if (Settings.quick.on("windows")) items.push(...windowItems(text));
            if (Settings.quick.on("files")) items.push(...fileItems());
            if (Settings.quick.on("settings")) items.push(...settingsItems(text));
            if (Settings.quick.on("clipboard")) items.push(...clipboardItems(text));
            if (Settings.quick.on("web")) items.push(...webItems(text));
        }
        return { mode, text, items: Rank.rank(items) };
    }

    // ---- sources -------------------------------------------------------------------------------------------------

    function inert(title, glyph) {
        return { key: "inert:" + title, source: "hint", hint: true, inert: true, title, sub: "", glyph, hl: [], rel: 0, primary: "", actions: [] };
    }

    function fileGlyph(kind, path) {
        if (kind === "dir") return "folder";
        const ext = Match.extension(path);
        if (Match.isImage(path)) return "image";
        if (ext === "pdf") return "picture_as_pdf";
        if (["mp3", "flac", "ogg", "opus", "wav", "m4a"].includes(ext)) return "music_note";
        if (["mp4", "mkv", "webm", "mov", "avi"].includes(ext)) return "movie";
        if (["zip", "tar", "gz", "xz", "zst", "7z", "rar"].includes(ext)) return "folder_zip";
        if (["rs", "py", "js", "mjs", "ts", "qml", "c", "h", "cpp", "hpp", "go", "java", "lua", "sh", "bash", "zsh", "fish", "rb", "php", "nix", "toml", "json", "yaml", "yml"].includes(ext)) return "code";
        if (Match.isText(path)) return "description";
        return "draft";
    }
    // Results that belong to an older query stay on screen until the newer answer arrives, so the list does not blink.
    function fileItems() {
        if (!Wernixd.connected) return Wernixd.triedAndFailed ? [fileHint()] : [];
        const asked = Wernixd.resultsFor, found = Wernixd.results;
        const best = found.reduce((m, r) => Math.max(m, r.score ?? 0), 0);
        return found.map(r => ({
            key: "file:" + r.path, source: "files", title: r.name, sub: Match.tidy(Match.dirname(r.path), home),
            hl: r.hl ?? Match.ranges(asked, r.name), glyph: fileGlyph(r.kind, r.path),
            path: r.path, kind: r.kind, rel: Rank.fileRelevance(asked, r.name, r.score ?? 0, best),
            primary: "open",
            actions: [{ id: "folder", label: "Open containing folder", icon: "folder_open" },
                      { id: "copy", label: "Copy path", icon: "content_copy" },
                      ...(r.kind === "dir" ? [] : [{ id: "openwith", label: "Open with…", icon: "open_in_new" }])] }));
    }
    function fileHint() {
        return { key: "hint:files", source: "files", hint: true, title: "File search is off — start wernixd", sub: "Press Enter to start it",
                 glyph: "folder_off", hl: [], rel: 0, primary: "start", actions: [] };
    }

    function settingsItems(q) {
        const out = [];
        const needle = q.toLowerCase();
        for (const p of SettingsIndex.pages) {
            const rel = Math.max(Rank.nameRelevance(q, p.name), (p.about + " " + p.name).toLowerCase().includes(needle) ? 0.28 : 0);
            if (rel > 0) out.push({ key: "page:" + p.file, source: "settings", title: p.name, sub: "Settings", hl: Match.ranges(q, p.name), glyph: p.icon,
                                    page: p, rel, primary: "open", actions: [] });
        }
        for (const e of SettingsIndex.search(q))
            out.push({ key: "setting:" + e.id, source: "settings", title: e.title, sub: "Settings › " + e.crumb, hl: Match.ranges(q, e.title), glyph: SettingsIndex.pageOf(e.page).icon,
                       entry: e, rel: Math.max(Rank.nameRelevance(q, e.title), 0.28), primary: "open", actions: [] });
        return out.sort((a, b) => b.rel - a.rel).slice(0, 8);
    }

    function calcItems(q) {
        const conv = Convert.convert(q);
        const v = conv ? null : QuickCalc.evaluate(q);
        if (!conv && v === null) return [];
        const result = conv ? conv.text : v;
        const expression = conv ? conv.from + " = " + conv.text : q + " = " + v;
        return [{ key: "calc", source: "calc", title: result, sub: (conv ? conv.from + " · Unit conversion" : q + " · Calculator"), glyph: conv ? "swap_horiz" : "calculate", hl: [],
                  result, expression, rel: 1, first: true, primary: "copy",
                  actions: [{ id: "copy", label: "Copy result", icon: "content_copy" }, { id: "copyexpr", label: "Copy expression", icon: "notes" }] }];
    }

    function windowClass(t) { return t.lastIpcObject?.class || t.wayland?.appId || ""; }
    function windowItems(q) {
        const out = [];
        for (const t of Hyprland.toplevels.values) {
            const cls = windowClass(t), name = t.title || cls;
            if (name === "") continue;
            const rel = Math.max(Rank.nameRelevance(q, name), 0.9 * Rank.nameRelevance(q, cls));
            if (rel <= 0) continue;
            const entry = DesktopEntries.heuristicLookup(cls);
            const ws = t.workspace?.name ?? "";
            out.push({ key: "win:" + t.address, source: "windows", title: name, sub: (cls || "Window") + (ws !== "" ? " · workspace " + ws : ""),
                       hl: Match.ranges(q, name), iconName: entry?.icon ?? cls.toLowerCase(), glyph: "", toplevel: t, rel, primary: "focus",
                       actions: [{ id: "focus", label: "Switch to window", icon: "open_in_new" }, { id: "close", label: "Close window", icon: "close" }] });
        }
        return out.sort((a, b) => b.rel - a.rel).slice(0, 6);
    }

    function clipboardItems(q) {
        const needle = q.toLowerCase();
        const out = [];
        for (const e of ClipboardHistory.entries) {
            const line = e.isImage ? e.text : e.text.split("\n")[0].trim() || "(blank)";
            if (!e.text.toLowerCase().includes(needle)) continue;
            out.push({ key: "clip:" + e.id, source: "clipboard", title: line, sub: e.isImage ? "Clipboard · picture" : "Clipboard · " + (e.text.length > 60 || e.text.includes("\n") ? e.text.length + " characters" : "text"),
                       hl: e.isImage ? [] : Match.ranges(q, line), glyph: e.isImage ? "image" : "content_paste", clip: e,
                       rel: Math.max(Rank.nameRelevance(q, line), 0.3), primary: "copy",
                       actions: [{ id: "copy", label: "Copy again", icon: "content_copy" }, { id: "delete", label: "Delete from history", icon: "delete" }] });
        }
        return out.sort((a, b) => b.rel - a.rel).slice(0, 6);
    }

    function commandItems(q) {
        const items = [];
        if (q !== "") items.push({ key: "cmd:" + q, source: "commands", title: q, sub: Match.risky(q) ? "Run in a terminal · press Enter twice to confirm" : "Run in a terminal",
                                   glyph: "terminal", command: q, risky: Match.risky(q), mono: true, hl: [], rel: 1, first: true, primary: "run", actions: [] });
        for (const a of Actions.available) {
            const rel = q === "" ? 0.5 : Rank.nameRelevance(q, a.name);
            if (rel > 0) items.push({ key: "action:" + a.name, source: "commands", title: a.name, sub: "Session action", glyph: a.icon, action: a, hl: q ? Match.ranges(q, a.name) : [], rel, primary: "run", actions: [] });
        }
        return items;
    }

    // The fallback row is always last. A web address also gets a row of its own that opens it directly.
    function webItems(q) {
        const items = [];
        const url = Match.asUrl(q);
        if (url !== "") items.push({ key: "url", source: "web", title: "Open " + url, sub: "In your browser", glyph: "language", url, hl: [], rel: 0.95, primary: "open", actions: [] });
        items.push({ key: "web", source: "web", title: "Search the web for “" + q + "”", sub: Sources.engineName(Settings.quick.engine), glyph: "travel_explore",
                     url: Sources.searchUrl(Settings.quick.engine, Settings.quick.customEngine, q), hl: [], rel: 0, fallback: true, primary: "open", actions: [] });
        return items;
    }

    function emojiItems(q) {
        const list = q === "" ? Emoji.popular() : Emoji.search(q, 40);
        return list.slice(0, 40).map((e, i) => ({ key: "emoji:" + e.char, source: "emoji", title: e.words, sub: "Emoji", glyph: "", emoji: e.char, hl: q ? Match.ranges(q, e.words) : [],
                                                  rel: q === "" ? 0.9 - i * 0.01 : Math.max(0.25, Rank.nameRelevance(q, e.words)), primary: "copy", actions: [] }));
    }

    // The app picker behind "Open with…" on a file (the only place Quick lists apps).
    function openWithItems(q) {
        const apps = q === "" ? Apps.entries.slice().sort((a, b) => a.name.localeCompare(b.name)) : LauncherSearch.rankApps(Apps.entries, q);
        return apps.slice(0, 40).map(e => ({ key: "openwith:" + e.id, source: "openwith", title: e.name, sub: e.comment || e.genericName || "Open " + QuickState.openWith.title,
                                             hl: q ? Match.ranges(q, e.name) : [], iconName: e.icon, glyph: "", entry: e, rel: 1, primary: "launch", actions: [] }));
    }

    // ---- doing something with a result ---------------------------------------------------------------------------

    // Runs action `id` (or the result's primary one) on a result. Returns true when Quick should close afterwards.
    function perform(item, id) {
        const act = id || item.primary;
        const copy = text => Quickshell.execDetached(["wl-copy", text]);
        switch (item.source) {
        case "files":
            if (act === "start") { Wernixd.connect(); Quickshell.execDetached(["sh", "-c", "systemctl --user start wernixd.service 2>/dev/null || { command -v wernixd >/dev/null && setsid wernixd >/dev/null 2>&1 & }"]); return false; }
            if (act === "open") { Quickshell.execDetached(["xdg-open", item.path]); Wernixd.opened(item.path); }
            else if (act === "folder") { showInFolder(item.path); Wernixd.opened(item.path); }
            else if (act === "copy") copy(item.path);
            else if (act === "openwith") { QuickState.openWith = item; return false; }
            return true;
        case "openwith": {
            const file = QuickState.openWith;
            Quickshell.execDetached([...item.entry.command, file.path]);
            Wernixd.opened(file.path);
            QuickState.openWith = null;
            return true;
        }
        case "settings":
            if (item.entry) SettingsState.openEntry(item.entry);
            else { SettingsState.query = ""; SettingsState.page = SettingsIndex.pageIndex(item.page.file); }
            SettingsState.open = true;
            return true;
        case "calc": copy(act === "copyexpr" ? item.expression : item.result); return true;
        case "windows":
            if (act === "close") { Hyprland.dispatch('hl.dsp.window.close({ window = "address:' + addr(item.toplevel) + '" })'); return false; }
            Hyprland.dispatch('hl.dsp.focus({ window = "address:' + addr(item.toplevel) + '" })');
            return true;
        case "clipboard":
            if (act === "delete") { ClipboardHistory.remove(item.clip.id); return false; }
            ClipboardHistory.copy(item.clip.id);
            return true;
        case "commands":
            if (item.action) { Quickshell.execDetached(item.action.cmd); return true; }
            Quickshell.execDetached(Sources.terminalCommand(Settings.quick.terminal, item.command));
            return true;
        case "web":
            Quickshell.execDetached(["xdg-open", item.url]);
            return true;
        case "emoji": copy(item.emoji); return true;
        case "hint": return false;
        }
        return true;
    }
    function showInFolder(path) {
        Quickshell.execDetached(["sh", "-c", 'dbus-send --session --dest=org.freedesktop.FileManager1 /org/freedesktop/FileManager1 org.freedesktop.FileManager1.ShowItems array:string:"file://$1" string:"" >/dev/null 2>&1 || xdg-open "$(dirname "$1")"', "sh", path]);
    }
    function addr(t) { return t.address.startsWith("0x") ? t.address : "0x" + t.address; }
}
