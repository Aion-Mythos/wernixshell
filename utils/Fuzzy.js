// Tiny fuzzy matcher. Returns a score (higher = better) or -1 when `query` is not a
// subsequence of `text`. Letters must appear in order, but not next to each other:
// "ffx" matches "Firefox". Bonuses: consecutive letters, word starts, matching the start.
.pragma library

function score(query, text) {
    const q = query.toLowerCase(), t = text.toLowerCase();
    let ti = 0, total = 0, streak = 0;
    for (let qi = 0; qi < q.length; qi++) {
        const found = t.indexOf(q[qi], ti);
        if (found < 0) return -1;
        const atWordStart = found === 0 || " -_.".includes(t[found - 1]);
        streak = found === ti && qi > 0 ? streak + 1 : 0;
        total += 1 + streak * 2 + (atWordStart ? 3 : 0) - (found - ti) * 0.1;
        ti = found + 1;
    }
    return total - t.length * 0.01;   // tiny penalty so shorter names win ties
}
