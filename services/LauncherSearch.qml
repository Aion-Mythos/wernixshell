pragma Singleton
import QtQuick
import Quickshell
import qs.config
import "../utils/Fuzzy.js" as Fuzzy
import "../utils/Calc.js" as Calc
import "../utils/Categories.js" as Categories

Singleton {
    // Turns the launcher text into what the panel shows:  { mode, sections: [{ title, items }] }
    // An item is { key, name, sub, glyph or iconName, entry (apps only), run() }.
    // Modes: ">" actions ("list" mode), otherwise "apps": a maths expression
    // first, then apps. With nothing typed, apps come in sections: favourites, recent, all A to Z.
    function search(query, category) {
        const q = query.trim();
        const list = items => ({ mode: "list", sections: [{ title: "", items }] });

        if (query.startsWith(">")) {                       // actions
            return list(rank(Actions.available, q.slice(1).trim(), a => a.name).map(a => ({
                key: "action:" + a.name, name: a.name, sub: "Action", glyph: a.icon,
                run: () => Quickshell.execDetached(a.cmd)
            })));
        }

        // The apps, narrowed to one category chip if one is picked.
        const pool = category && category !== "All"
            ? Apps.entries.filter(e => Categories.chipsFor(e.categories).includes(category))
            : Apps.entries;
        const appItem = e => ({ key: "app:" + e.id, name: e.name, sub: e.comment || e.genericName || "",
                                iconName: e.icon, entry: e, run: () => Apps.launch(e) });

        if (q === "") {
            const favs = Settings.launcher.favourites.map(id => pool.find(e => e.id === id)).filter(e => e);
            const recent = Apps.recent.map(id => pool.find(e => e.id === id)).filter(e => e && !favs.includes(e)).slice(0, 8);
            const all = pool.slice().sort((a, b) => a.name.localeCompare(b.name));
            return { mode: "apps", sections: [
                { title: "Favourites", items: favs.map(appItem) },
                { title: "Recent", items: recent.map(appItem) },
                { title: "All apps", items: all.map(appItem) }
            ] };
        }

        const items = [];
        const calc = Calc.evaluate(q);                     // a calculation goes on top
        if (calc !== null)
            items.push({ key: "calc", name: "= " + calc, sub: "Enter copies the result", glyph: "calculate",
                         run: () => Quickshell.execDetached(["wl-copy", "--", calc]) });
        rankApps(pool, q).forEach(e => items.push(appItem(e)));
        return { mode: "apps", sections: [{ title: "", items }] };
    }

    // Apps match on more than the name: generic name ("Web Browser"), keywords and the command all count, but a
    // name match always ranks above them. Names use the fuzzy matcher; the other fields need a plain substring.
    function appScore(e, needle) {
        const n = needle.toLowerCase();
        let best = Fuzzy.score(needle, e.name);
        const extras = [[e.genericName, 0.5], [(e.keywords || []).join(" "), 0.4], [e.execString.split(/\s+/)[0].split("/").pop(), 0.4],
                        [(e.categories || []).join(" "), 0.2]];
        for (const [text, weight] of extras)
            if (text && text.toLowerCase().includes(n)) best = Math.max(best, weight * (1 + n.length));
        return best;
    }
    function rankApps(entries, needle) {
        return entries
            .map(e => ({ e, s: appScore(e, needle) }))
            .filter(x => x.s >= 0)
            .sort((a, b) => (b.s + Math.log1p(Apps.counts[b.e.id] ?? 0)) - (a.s + Math.log1p(Apps.counts[a.e.id] ?? 0)))
            .map(x => x.e);
    }

    // Fuzzy-filter `items` by text(item), best first. `bonus(item)` adds a usage boost.
    function rank(items, needle, text, bonus) {
        bonus = bonus ?? (() => 0);
        if (needle === "") return items;
        return items
            .map(i => ({ i, s: Fuzzy.score(needle, text(i)) }))
            .filter(x => x.s >= 0)
            .sort((a, b) => (b.s + Math.log1p(bonus(b.i))) - (a.s + Math.log1p(bonus(a.i))))
            .map(x => x.i);
    }
}
