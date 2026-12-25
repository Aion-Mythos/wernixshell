.pragma library
// Synced lyrics from lrclib.net: reading them, and finding the right ones.

// "[01:02.5] some words" lines as [{ time, text }], in seconds.
function parse(lrc) {
    const out = [];
    for (const line of (lrc ?? "").split("\n")) {
        const m = line.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/);
        if (m) out.push({ time: parseInt(m[1]) * 60 + parseFloat(m[2]), text: m[3] });
    }
    return out;
}
// The title without what players add to it: "Song (feat. Someone) - Remastered 2011" is "Song".
function plain(title) {
    const extra = "feat\\.?|ft\\.?|with|remaster(?:ed)?|live|mono|stereo|version|edit|mix|official|lyrics?|audio|video|explicit|bonus|deluxe|from";
    const short = title.replace(new RegExp("\\s*[(\\[][^)\\]]*\\b(?:" + extra + ")(?![a-z])[^)\\]]*[)\\]]", "gi"), "")
                       .replace(new RegExp("\\s+-\\s+[^-]*\\b(?:" + extra + ")(?![a-z]).*$", "i"), "").trim();
    return short || title;
}
// Of the songs a search found, the lyrics of the one closest in length; none when they all differ by more than 6 seconds,
// because the lines would come at the wrong moment.
function closest(found, seconds) {
    const near = found.filter(s => s.syncedLyrics && Math.abs(s.duration - seconds) <= 6)
                      .sort((a, b) => Math.abs(a.duration - seconds) - Math.abs(b.duration - seconds));
    return near.length > 0 ? near[0].syncedLyrics : "";
}
