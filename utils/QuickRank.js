// How Quick orders results from different sources in one list. Every source turns its matches into a relevance between
// 0 and 1 (nameRelevance for names, fileRelevance for wernixd answers), then rank() sorts them with one deterministic rule.
// The formula is written out in docs/quick.md. Pure functions, no QML: tests/utils.test.mjs covers them.
.pragma library

// Source order, used only to break exact ties. Calculator and web have their own place (see tierOf).
const sourceOrder = ["calc", "planner", "projects", "windows", "files", "settings", "clipboard", "commands", "emoji", "web"];
// A small bonus per source: closing or switching a window and jumping to a file are what people usually mean. It is
// kept below the gap between two match classes (0.05 < 0.15), so a better match always wins over a source bonus.
const bias = { projects: 0.05, windows: 0.04, files: 0.03, settings: 0.02 };
const minRelevance = 0.14;       // anything weaker than a loose letters-in-order match is not shown
const maxResults = 30;

// "> ls" -> commands, "? cats" -> web, ": fire" -> emoji, anything else -> all sources. `text` is what follows the prefix.
function parseMode(query) {
    const modes = { ">": "commands", "?": "web", ":": "emoji" };
    const mode = modes[query.charAt(0)];
    return mode ? { mode, text: query.slice(1).trim() } : { mode: "all", text: query.trim() };
}

// How well `text` answers `query`, 0..1. Classes, best first:
//   1.00 same text                 0.96 same name without its extension
//   0.80-0.95 starts with it       0.62-0.77 a word starts with it
//   0.42-0.57 contains it          0.40-0.50 contains every word of the query
//   0.10-0.35 the letters appear in order ("ffx" in "Firefox"), higher when they sit close together
// Inside a class a shorter text scores higher (the query covers more of it).
function nameRelevance(query, text) {
    const q = String(query).trim().toLowerCase(), n = String(text).toLowerCase();
    if (q === "" || n === "") return 0;
    if (n === q) return 1;
    const dot = n.lastIndexOf(".");
    if (dot > 0 && n.slice(0, dot) === q) return 0.96;
    const ratio = Math.min(1, q.length / n.length);
    if (n.startsWith(q)) return 0.80 + 0.15 * ratio;
    if (n.split(/[\s\-_.\/()]+/).some(p => p !== "" && p.startsWith(q))) return 0.62 + 0.15 * ratio;
    if (n.includes(q)) return 0.42 + 0.15 * ratio;
    const words = q.split(/\s+/).filter(w => w !== "");
    if (words.length > 1 && words.every(w => n.includes(w))) return 0.40 + 0.10 * Math.min(1, words.join("").length / n.length);
    const letters = q.replace(/\s+/g, "");
    let first = -1;
    for (let k = 0; k < n.length; k++) if (n[k] === letters[0] && (k === 0 || " -_./".includes(n[k - 1]))) { first = k; break; }
    if (first < 0) first = n.indexOf(letters[0]);
    if (first < 0) return 0;
    let at = first;
    for (let i = 1; i < letters.length; i++) {
        at = n.indexOf(letters[i], at + 1);
        if (at < 0) return 0;
    }
    return 0.10 + 0.25 * Math.min(1, letters.length / (at - first + 1));
}

// A wernixd result. Its own score already holds its frecency (what you open, and how recently) and the file's age, but
// it is only comparable inside one answer, so it is scaled by the best score of that answer. The name decides: a file
// that is the best of its answer is worth exactly its name match, one that scored much lower (rarely opened, old, deep
// in the tree) loses up to a fifth of it, and a file that only matched through its folder name stays weak. So a file
// never gets an advantage over another source just for being a file.
//   relevance = nameRelevance * (0.8 + 0.2 * score / bestScore)      (0.25 * score / bestScore without a name hit)
function fileRelevance(query, name, score, bestScore) {
    const nameRel = nameRelevance(query, name);
    const scaled = bestScore > 0 ? Math.max(0, Math.min(1, score / bestScore)) : 0;
    return nameRel > 0 ? nameRel * (0.8 + 0.2 * scaled) : 0.25 * scaled;
}

// 0 = pinned on top (an exact calculator or conversion result, the command you typed), 1 = ranked, 2 = the web fallback.
function tierOf(item) { return item.first ? 0 : item.fallback ? 2 : 1; }
function scoreOf(item) { return item.hint ? -1 : item.rel + (bias[item.source] ?? 0); }
function orderOf(item) { const i = sourceOrder.indexOf(item.source); return i < 0 ? sourceOrder.length : i; }

// Sorts results from all sources. An item is { key, source, title, rel, first?, fallback?, hint? }.
// Order: pinned first; then ranked by rel + the source bonus; then the hint rows (wernixd is off) and finally the web fallback.
// Ties go to the source order, then the shorter title, then the title's letters, then the key: the same input always gives the same list.
function rank(items, limit) {
    const cap = limit ?? maxResults;
    const keep = items.filter(it => it.first || it.fallback || it.hint || it.rel >= minRelevance);
    const cmp = (a, b) => {
        const ta = tierOf(a), tb = tierOf(b);
        if (ta !== tb) return ta - tb;
        const sa = Math.round(scoreOf(a) * 1e6), sb = Math.round(scoreOf(b) * 1e6);
        if (sa !== sb) return sb - sa;
        const oa = orderOf(a), ob = orderOf(b);
        if (oa !== ob) return oa - ob;
        const la = String(a.title).length, lb = String(b.title).length;
        if (la !== lb) return la - lb;
        const ka = String(a.title).toLowerCase(), kb = String(b.title).toLowerCase();
        if (ka !== kb) return ka < kb ? -1 : 1;
        return String(a.key) < String(b.key) ? -1 : String(a.key) > String(b.key) ? 1 : 0;
    };
    const sorted = keep.slice().sort(cmp);
    const out = [];
    let ranked = 0;
    for (const it of sorted) {
        if (tierOf(it) === 1 && !it.hint) { if (ranked >= cap) continue; ranked++; }
        out.push(it);
    }
    return out;
}
