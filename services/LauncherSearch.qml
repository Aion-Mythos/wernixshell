// What the launcher shows, and what picking it does. An item is a plain object with: key, kind ("app", "window",
// "action" or "calc"), name, sub, hl, iconName or glyph, entry (apps only) and windows.
// `windows` are the open windows behind it (most recently used first); an app that has some is running, so picking it
// goes to the first one instead of starting it again. (Keep braces out of this header above the pragma.)
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config
import "../utils/Fuzzy.js" as Fuzzy
import "../utils/Calc.js" as Calc
import "../utils/Categories.js" as Categories
import "../utils/LaunchRank.js" as Rank
import "../utils/QuickMatch.js" as Match
import "../utils/Overview.js" as OverviewLayout

Singleton {
    id: launcher

    // Every open window, the most recently used first.
    // (heuristicLookup does not notify, so reading the app list makes this run again once it is loaded)
    readonly property var windows: (DesktopEntries.applications.values, Hyprland.toplevels.values).map(t => {
        const cls = t.lastIpcObject?.class || t.wayland?.appId || "";
        const entry = cls === "" ? null : DesktopEntries.heuristicLookup(cls);
        return { address: t.address, title: t.title || cls, cls, appId: entry?.id ?? "", appName: entry?.name ?? cls,
                 iconName: entry?.icon ?? cls.toLowerCase(), ws: t.workspace?.name ?? "", floating: !!t.lastIpcObject?.floating,
                 order: t.lastIpcObject?.focusHistoryID ?? 999 };
    }).filter(w => w.title !== "").sort((a, b) => a.order - b.order || a.address.localeCompare(b.address))

    function where(w) { return w.ws === "" ? "" : w.ws.startsWith("special") ? "Special workspace" : "Workspace " + w.ws; }

    function appItem(e, query) {
        const open = windows.filter(w => w.appId === e.id && !w.ws.startsWith("special"));
        return { key: "app:" + e.id, kind: "app", name: e.name, iconName: e.icon, glyph: "", entry: e, windows: open,
                 hl: query ? Match.ranges(query, e.name) : [],
                 sub: open.length > 1 ? open.length + " windows open" : open.length ? "Open, " + where(open[0]).toLowerCase() : e.comment || e.genericName || "" };
    }
    function windowItem(w, query) {
        return { key: "win:" + w.address, kind: "window", name: w.title, iconName: w.iconName, glyph: "", entry: null, windows: [w],
                 hl: query ? Match.ranges(query, w.title) : [], sub: w.appName + (w.ws === "" ? "" : ", " + where(w).toLowerCase()) };
    }

    // Before you type: the apps you use, and the open windows. The window you are on goes last, so the first one is
    // the one you most likely want to go back to.
    function homeApps(limit) {
        return Rank.home(Apps.entries, Settings.launcher.favourites, Apps.counts, limit).map(e => appItem(e, ""));
    }
    function homeWindows() {
        const list = windows.length > 1 ? [...windows.slice(1), windows[0]] : windows;
        return list.map(w => windowItem(w, ""));
    }

    function categories() { return Categories.present(Apps.entries); }
    function allApps(category) {
        return Apps.entries.filter(e => category === "All" || Categories.chipsFor(e.categories).includes(category))
            .sort((a, b) => a.name.localeCompare(b.name)).map(e => appItem(e, ""));
    }

    // Apps match on more than the name: generic name ("Web Browser"), keywords, the command and categories count too.
    function row(e) {
        return { key: e.id, name: e.name, entry: e, count: Apps.counts[e.id] ?? 0, favourite: Apps.isFavourite(e.id),
                 running: windows.some(w => w.appId === e.id),
                 extras: [[e.genericName, 120], [(e.keywords || []).join(" "), 100], [e.execString.split(/\s+/)[0].split("/").pop(), 100],
                          [(e.categories || []).join(" "), 60]] };
    }
    function rankApps(entries, needle) { return Rank.rank(needle.trim(), entries.map(row), Fuzzy.score).map(r => r.entry); }

    // The one ranked list for what you typed. ">" shows the session actions.
    function search(query) {
        if (query.startsWith(">")) {
            const needle = query.slice(1).trim();
            const all = Actions.available.map(a => ({ key: a.name, name: a.name, action: a }));
            return (needle === "" ? all : Rank.rank(needle, all, Fuzzy.score)).map(r => ({
                key: "action:" + r.name, kind: "action", name: r.name, sub: "Session action · hold to run", glyph: r.action.icon, iconName: "",
                entry: null, windows: [], action: r.action, hl: needle ? Match.ranges(needle, r.name) : []
            }));
        }
        const q = query.trim();
        if (q === "") return [];
        // Apps and window titles are ranked together; a window is left out when its app is in the list already.
        const apps = Rank.rank(q, Apps.entries.map(row), Fuzzy.score);
        const titles = Rank.rank(q, windows.map(w => ({ key: w.address, name: w.title, window: true, w })), Fuzzy.score);
        const shown = apps.map(r => r.entry.id);
        const found = Rank.rank(q, apps.slice(0, 40).concat(titles.filter(r => !shown.includes(r.w.appId))), Fuzzy.score);
        const items = found.map(r => r.window ? windowItem(r.w, q) : appItem(r.entry, q));
        const calc = Calc.evaluate(q);                     // a calculation goes on top
        if (calc !== null)
            items.unshift({ key: "calc", kind: "calc", name: "= " + calc, sub: "Enter copies the result", glyph: "calculate",
                            iconName: "", entry: null, windows: [], result: calc, hl: [] });
        return items;
    }

    // ---- doing something -----------------------------------------------------------------------------------------

    function address(w) { return "address:" + (w.address.startsWith("0x") ? "" : "0x") + w.address; }

    // Closing the launcher gives the keyboard back, and Hyprland then focuses the last window again. So the launcher
    // closes first and the command goes out a moment later.
    property string pending: ""
    Timer { id: released; interval: 120; onTriggered: Hyprland.dispatch(launcher.pending) }
    function focusWindow(w) {
        LauncherState.open = false;
        pending = 'hl.dsp.focus({ window = "' + address(w) + '" })';
        released.restart();
    }
    function workspaces() {
        return OverviewLayout.workspaces(Hyprland.workspaces.values.map(w => ({ id: w.id, name: w.name })));
    }
    function toggleFloating(w) { Hyprland.dispatch('hl.dsp.window.float({ window = "' + address(w) + '" })'); }
    function moveWindow(w, ws) {
        Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + JSON.stringify(OverviewLayout.target(ws)) + ', follow = false, window = "' + address(w) + '" })');
    }
    function closeWindow(w) { Hyprland.dispatch('hl.dsp.window.close({ window = "' + address(w) + '" })'); }

    // Enter: go to the running app, or open it. With `fresh` (Ctrl+Enter) it opens a new one even when it runs.
    function activate(item, fresh) {
        if (item.windows.length && !(fresh && item.entry)) { focusWindow(item.windows[0]); return; }
        LauncherState.open = false;
        if (item.kind === "app") Apps.launch(item.entry);
        else if (item.kind === "action") Quickshell.execDetached(item.action.cmd);
        else if (item.kind === "calc") Quickshell.execDetached(["wl-copy", "--", item.result]);
    }
}
