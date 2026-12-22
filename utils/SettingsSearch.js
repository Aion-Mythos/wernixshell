// Finds settings for the search box. Every word you type must appear somewhere in an entry's title, description,
// keywords or page name. Title matches rank first, then the start of a word, then anything else.
.pragma library

function search(entries, query) {
    const words = query.toLowerCase().split(/\s+/).filter(w => w !== "");
    if (!words.length) return [];
    const scored = [];
    for (const e of entries) {
        const title = e.title.toLowerCase();
        const hay = [title, (e.description || "").toLowerCase(), (e.keywords || "").toLowerCase(), e.pageName.toLowerCase(), (e.crumb || "").toLowerCase()].join(" ");
        if (!words.every(w => hay.includes(w))) continue;
        let score = 0;
        for (const w of words) {
            if (title.startsWith(w)) score += 6;
            else if (title.includes(" " + w)) score += 4;
            else if (title.includes(w)) score += 3;
            else score += 1;
        }
        scored.push({ e, score });
    }
    return scored.sort((a, b) => b.score - a.score || a.e.title.localeCompare(b.e.title)).map(x => x.e);
}
