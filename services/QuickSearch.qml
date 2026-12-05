// What Quick shows for the text you typed. find(query, filter) returns the groups of results and perform() does the
// work when you pick one. (Keep braces out of this header: Quickshell stops looking for "pragma Singleton" at the first one.)
//
// A result is a plain object with these fields: key, source, title, sub, hl (matched character ranges), one of iconName,
// glyph, thumb or emoji, quality (0..3, how well the title fits the query), and actions (a list of id, label and icon).
// actions[0] is what Enter does, actions[1] Ctrl+Enter, actions[2] Alt+Enter; the right-arrow menu lists all of them.
// The sources are in utils/QuickSources.js; Settings > Quick turns them on and off and orders them.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config
import "../utils/Fuzzy.js" as Fuzzy
import "../utils/QuickCalc.js" as QuickCalc
import "../utils/Convert.js" as Convert
import "../utils/Emoji.js" as Emoji
import "../utils/QuickMatch.js" as Match
import "../utils/QuickSources.js" as Sources

Singleton {
    id: quick

    readonly property string home: Paths.home
    // How many results a group may show in the "All" view; a single-source filter shows many more.
    readonly property var allLimits: ({ calc: 1, apps: 5, windows: 4, files: 6, settings: 4, clipboard: 3, web: 1, emoji: 0, commands: 8 })

    // Called once per keystroke (not from a binding): starts the asynchronous file search.
    function prepare(query, filter) {
        const q = query.trim();
        const wantFiles = Settings.quick.on("files") && (filter === "all" || filter === "files")
                          && !query.startsWith(">") && !query.startsWith(":") && q !== "";
        Wernixd.search(wantFiles ? q : "");
    }

    function find(query, filter) {
        const mode = query.startsWith(">") ? "commands" : query.startsWith(":") ? "emoji" : "all";
        const q = (mode === "all" ? query : query.slice(1)).trim();
        const out = [];
        const add = (id, title, items) => { if (items.length) out.push({ id, title, items }); };

        if (QuickState.openWith) {                         // choosing an app for a file
            const files = QuickState.openWith;
            const apps = q === "" ? Apps.entries.slice().sort((a, b) => a.name.localeCompare(b.name)) : LauncherSearch.rankApps(Apps.entries, q);
            return { mode: "openwith", sections: [{ id: "apps", title: "Open " + files.title + " with", items: apps.slice(0, 40).map(e => appItem(e, q, true)) }] };
        }
        if (mode === "commands") {
            if (Settings.quick.on("commands")) add("commands", "Run", commandItems(q));
            return { mode, sections: out };
        }
        if (mode === "emoji") {
            if (Settings.quick.on("emoji")) add("emoji", "Emoji", emojiItems(q, 40));
            return { mode, sections: out };
        }

        const one = filter !== "all" ? filter : "";         // a filter chip narrows to one source
        for (const id of Settings.quick.sources) {
            if (one !== "" && id !== one) continue;
            const limit = one !== "" ? 40 : allLimits[id] ?? 4;
            if (limit === 0) continue;
            const title = Sources.byId(id)?.name ?? id;
            if (q === "") {                                 // nothing typed: only the lists that make sense without a query
                if (id === "apps" && one === "apps") { const r = recentApps(); add("apps", "Recent", r); }
                else if (id === "windows" && one === "windows") add("windows", title, windowItems("", limit));
                else if (id === "clipboard" && one === "clipboard") add("clipboard", title, clipboardItems("", 12));
                else if (id === "emoji" && one === "emoji") add("emoji", title, emojiItems("", 24));
                else if (id === "files" && one === "files" && Wernixd.triedAndFailed) add("files", title, [fileHint()]);
                continue;
            }
            let items = [];
            if (id === "calc") items = calcItems(q);
            else if (id === "apps") items = appItems(q, limit);
            else if (id === "windows") items = windowItems(q, limit);
            else if (id === "files") items = fileItems(q, limit);
            else if (id === "settings") items = settingsItems(q, limit);
            else if (id === "clipboard") items = clipboardItems(q, limit);
            else if (id === "web") items = webItems(q);
            else if (id === "emoji") items = one === "emoji" ? emojiItems(q, limit) : [];
            if (items.length) out.push({ id, title: id === "calc" ? "" : title, items });
        }
        return { mode, sections: arrange(out) };
    }

    // Sections keep the order from Settings, except that a group holding an exact or prefix match jumps ahead of groups
    // that only matched loosely. The calculator stays on top and the web fallback at the bottom.
    function arrange(sections) {
        const best = s => Math.max(...s.items.map(i => i.quality ?? 0));
        const weight = s => s.items[0]?.hint ? 1 : s.id === "calc" ? -2 : s.id === "web" ? (best(s) >= 3 ? -1.5 : 2) : best(s) >= 2 ? -1 : 0;
        return sections.map((s, i) => ({ s, i })).sort((a, b) => weight(a.s) - weight(b.s) || a.i - b.i).map(x => x.s);
    }

    // ---- sources -------------------------------------------------------------------------------------------------

    function appItem(e, q, picking) {
        return { key: "app:" + e.id, source: "apps", title: e.name, sub: e.comment || e.genericName || "", hl: q ? Match.ranges(q, e.name) : [],
                 iconName: e.icon, entry: e, quality: Match.quality(q, e.name), picking: picking === true,
                 actions: picking ? [{ id: "launch", label: "Open with " + e.name, icon: "open_in_new" }] : [
                     { id: "launch", label: "Open", icon: "play_arrow" },
                     { id: "favourite", label: Apps.isFavourite(e.id) ? "Remove from favourites" : "Add to favourites", icon: Apps.isFavourite(e.id) ? "star_half" : "star" },
                     { id: "location", label: "Show .desktop file", icon: "folder_open" }] };
    }
    function appItems(q, limit) { return LauncherSearch.rankApps(Apps.entries, q).slice(0, limit).map(e => appItem(e, q)); }
    function recentApps() {
        const favs = Settings.launcher.favourites.map(id => Apps.entries.find(e => e.id === id)).filter(e => e);
        const recent = Apps.recent.map(id => Apps.entries.find(e => e.id === id)).filter(e => e && !favs.includes(e));
        return [...favs, ...recent].slice(0, 12).map(e => appItem(e, ""));
    }

    function fileGlyph(kind, path) {
        if (kind === "dir") return "folder";
        const ext = Match.extension(path);
        if (Match.isImage(path)) return "image";
        if (ext === "pdf") return "picture_as_pdf";
        if (["mp3", "flac", "ogg", "opus", "wav", "m4a"].includes(ext)) return "music_note";
        if (["mp4", "mkv", "webm", "mov", "avi"].includes(ext)) return "movie";
        if (["zip", "tar", "gz", "xz", "zst", "7z", "rar"].includes(ext)) return "folder_zip";
        if (Match.isText(path)) return "description";
        return "draft";
    }
    function fileItems(q, limit) {
        if (!Wernixd.connected) return Wernixd.triedAndFailed ? [fileHint()] : [];
        // Results that belong to an older query stay on screen until the newer answer arrives, so the list does not blink.
        return Wernixd.results.slice(0, limit).map(r => ({
            key: "file:" + r.path, source: "files", title: r.name, sub: Match.tidy(Match.dirname(r.path), home),
            hl: r.hl ?? Match.ranges(Wernixd.resultsFor, r.name), glyph: fileGlyph(r.kind, r.path), thumb: Match.isImage(r.path) ? r.path : "",
            path: r.path, kind: r.kind, mtime: r.mtime, size: r.size, quality: Match.quality(Wernixd.resultsFor, r.name),
            took: Wernixd.tookUs,
            actions: [{ id: "open", label: r.kind === "dir" ? "Open folder" : "Open", icon: "open_in_new" },
                      { id: "folder", label: "Open containing folder", icon: "folder_open" },
                      { id: "copy", label: "Copy path", icon: "content_copy" },
                      ...(r.kind === "dir" ? [] : [{ id: "openwith", label: "Open with…", icon: "apps" }])] }));
    }
    function fileHint() {
        return { key: "hint:files", source: "files", hint: true, title: "File search is off — start wernixd", sub: "",
                 glyph: "folder_off", hl: [], quality: 0, actions: [{ id: "start", label: "Start wernixd", icon: "play_arrow" }] };
    }

    function settingsItems(q, limit) {
        const out = [];
        for (const p of SettingsIndex.pages) {
            const hit = Fuzzy.score(q, p.name) >= 0 && (Match.quality(q, p.name) > 0 || q.length >= 3) || (p.about + " " + p.name).toLowerCase().includes(q.toLowerCase());
            if (!hit) continue;
            out.push({ key: "page:" + p.file, source: "settings", title: p.name, sub: "Settings page · " + p.about, hl: Match.ranges(q, p.name), glyph: p.icon,
                       page: p, quality: Match.quality(q, p.name), actions: [{ id: "open", label: "Open page", icon: "open_in_new" }] });
        }
        for (const e of SettingsIndex.search(q))
            out.push({ key: "setting:" + e.id, source: "settings", title: e.title, sub: e.crumb + " · " + e.description, hl: Match.ranges(q, e.title),
                       glyph: SettingsIndex.pageOf(e.page).icon, entry: e, quality: Match.quality(q, e.title), actions: [{ id: "open", label: "Show in Settings", icon: "open_in_new" }] });
        return out.slice(0, limit);
    }

    function calcItems(q) {
        const items = [];
        const conv = Convert.convert(q);
        if (conv) items.push({ key: "calc", source: "calc", title: conv.text, sub: conv.from + " in " + conv.to, glyph: "swap_horiz", hl: [], quality: 3, result: conv.text,
                               expression: conv.from + " = " + conv.text, big: conv.text, actions: [{ id: "copy", label: "Copy result", icon: "content_copy" }, { id: "copyall", label: "Copy as sentence", icon: "notes" }] });
        const v = conv ? null : QuickCalc.evaluate(q);
        if (v !== null) items.push({ key: "calc", source: "calc", title: v, sub: q + " =", glyph: "calculate", hl: [], quality: 3, result: v,
                                     expression: q + " = " + v, big: v, actions: [{ id: "copy", label: "Copy result", icon: "content_copy" }, { id: "copyall", label: "Copy with expression", icon: "notes" }] });
        return items;
    }

    function windowClass(t) { return t.lastIpcObject?.class || t.wayland?.appId || ""; }
    function windowItems(q, limit) {
        const list = Hyprland.toplevels.values.filter(t => t.title !== "" || windowClass(t) !== "");
        const scored = [];
        for (const t of list) {
            const cls = windowClass(t), name = t.title || cls;
            const s = q === "" ? 0 : Math.max(Fuzzy.score(q, name), Fuzzy.score(q, cls) - 1);
            if (q !== "" && s < 0) continue;
            scored.push({ t, cls, name, s });
        }
        scored.sort((a, b) => b.s - a.s);
        return scored.slice(0, limit).map(x => {
            const entry = DesktopEntries.heuristicLookup(x.cls);
            const ws = x.t.workspace?.name ?? "";
            return { key: "win:" + x.t.address, source: "windows", title: x.name, sub: (x.cls || "window") + (ws !== "" ? " · workspace " + ws : ""),
                     hl: q ? Match.ranges(q, x.name) : [], iconName: entry?.icon ?? x.cls.toLowerCase(), glyph: "", toplevel: x.t, className: x.cls, workspace: ws,
                     quality: Match.quality(q, x.name), actions: [{ id: "focus", label: "Switch to window", icon: "open_in_new" }, { id: "close", label: "Close window", icon: "close" }] };
        });
    }

    function clipboardItems(q, limit) {
        const needle = q.toLowerCase();
        return ClipboardHistory.entries.filter(e => needle === "" || e.text.toLowerCase().includes(needle)).slice(0, limit).map(e => ({
            key: "clip:" + e.id, source: "clipboard", title: e.isImage ? e.text : e.text.split("\n")[0].trim() || "(blank)", sub: e.isImage ? "Picture" : (e.text.length > 60 || e.text.includes("\n") ? e.text.length + " characters" : "Text"),
            hl: needle !== "" && !e.isImage ? Match.ranges(q, e.text.split("\n")[0]) : [], glyph: e.isImage ? "image" : "content_paste", thumb: e.isImage ? e.thumb : "",
            clip: e, full: e.text, quality: needle !== "" ? Match.quality(q, e.text) : 0,
            actions: [{ id: "copy", label: "Copy again", icon: "content_copy" }, { id: "delete", label: "Delete from history", icon: "delete" }] }));
    }

    function commandItems(q) {
        const items = [];
        if (q !== "") items.push({ key: "cmd:" + q, source: "commands", title: q, sub: Match.risky(q) ? "Runs in a terminal · press Enter twice to confirm" : "Runs in a terminal · press Enter to confirm",
                                   glyph: "terminal", command: q, risky: Match.risky(q), mono: true, hl: [], quality: 3,
                                   actions: [{ id: "run", label: "Run in a terminal", icon: "terminal" }, { id: "silent", label: "Run in the background", icon: "play_arrow" }] });
        for (const a of LauncherSearch.rank(Actions.available, q, x => x.name))
            items.push({ key: "action:" + a.name, source: "commands", title: a.name, sub: "Session action", glyph: a.icon, action: a, hl: q ? Match.ranges(q, a.name) : [], quality: Match.quality(q, a.name),
                         actions: [{ id: "run", label: a.name, icon: a.icon }] });
        return items;
    }

    function webItems(q) {
        const items = [];
        const url = Match.asUrl(q);
        if (url !== "") items.push({ key: "url", source: "web", title: "Open " + url, sub: "In your browser", glyph: "language", url, hl: [], quality: 3,
                                     actions: [{ id: "open", label: "Open", icon: "open_in_new" }, { id: "copy", label: "Copy link", icon: "content_copy" }] });
        const target = Sources.searchUrl(Settings.quick.engine, Settings.quick.customEngine, q);
        items.push({ key: "web", source: "web", title: "Search the web for “" + q + "”", sub: Sources.engineName(Settings.quick.engine), glyph: "travel_explore", url: target, hl: [], quality: -1,
                     actions: [{ id: "open", label: "Search", icon: "open_in_new" }, { id: "copy", label: "Copy link", icon: "content_copy" }] });
        return items;
    }

    function emojiItems(q, limit) {
        return (q === "" ? Emoji.popular() : Emoji.search(q, limit)).slice(0, limit).map(e => ({
            key: "emoji:" + e.char, source: "emoji", title: e.words, sub: "Enter copies it", glyph: "", emoji: e.char, hl: q ? Match.ranges(q, e.words) : [], quality: 0,
            actions: [{ id: "copy", label: "Copy emoji", icon: "content_copy" }] }));
    }

    // ---- doing something with a result ---------------------------------------------------------------------------

    // Runs action `id` (or the default one) on a result. Returns true when Quick should close afterwards.
    function perform(item, id) {
        const act = id || item.actions?.[0]?.id;
        const copy = text => Quickshell.execDetached(["wl-copy", text]);
        switch (item.source) {
        case "files":
            if (act === "start") { Wernixd.connect(); Quickshell.execDetached(["sh", "-c", "systemctl --user start wernixd.service 2>/dev/null || { command -v wernixd >/dev/null && setsid wernixd >/dev/null 2>&1 & }"]); return false; }
            if (act === "open") { Quickshell.execDetached(["xdg-open", item.path]); Wernixd.opened(item.path); }
            else if (act === "folder") Quickshell.execDetached(["sh", "-c", 'dbus-send --session --dest=org.freedesktop.FileManager1 /org/freedesktop/FileManager1 org.freedesktop.FileManager1.ShowItems array:string:"file://$1" string:"" >/dev/null 2>&1 || xdg-open "$(dirname "$1")"', "sh", item.path]);
            else if (act === "copy") copy(item.path);
            else if (act === "openwith") { QuickState.openWith = item; return false; }
            return true;
        case "apps":
            if (item.picking) {
                const file = QuickState.openWith;
                Quickshell.execDetached([...item.entry.command, file.path]);
                Wernixd.opened(file.path);
                QuickState.openWith = null;
                return true;
            }
            if (act === "launch") Apps.launch(item.entry);
            else if (act === "favourite") { Apps.toggleFavourite(item.entry.id); return false; }
            else if (act === "location") Apps.openLocation(item.entry.id);
            return true;
        case "settings":
            if (item.entry) SettingsState.openEntry(item.entry);
            else { SettingsState.query = ""; SettingsState.page = SettingsIndex.pageIndex(item.page.file); }
            SettingsState.open = true;
            return true;
        case "calc": copy(act === "copyall" ? item.expression : item.result); return true;
        case "windows":
            if (act === "close") Hyprland.dispatch('hl.dsp.window.close({ window = "address:' + addr(item.toplevel) + '" })');
            else Hyprland.dispatch('hl.dsp.focus({ window = "address:' + addr(item.toplevel) + '" })');
            return true;
        case "clipboard":
            if (act === "delete") { ClipboardHistory.remove(item.clip.id); return false; }
            ClipboardHistory.copy(item.clip.id);
            return true;
        case "commands":
            if (item.action) { Quickshell.execDetached(item.action.cmd); return true; }
            if (act === "silent") Quickshell.execDetached(["sh", "-c", item.command]);
            else Quickshell.execDetached(Sources.terminalCommand(Settings.quick.terminal, item.command));
            return true;
        case "web":
            if (act === "copy") copy(item.url); else Quickshell.execDetached(["xdg-open", item.url]);
            return true;
        case "emoji": copy(item.emoji); return true;
        }
        return true;
    }
    function addr(t) { return t.address.startsWith("0x") ? t.address : "0x" + t.address; }
}
