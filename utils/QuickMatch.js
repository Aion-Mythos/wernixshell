// Small helpers for Quick: which characters of a result matched (to highlight them), rich text for the highlight,
// how good a match is, and nice sizes, ages and paths.
.pragma library

function escape(s) { return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;"); }

// Ranges [[start, end)] of `text` that the query's letters hit: first a whole-word / substring hit of each word, otherwise
// the letters in order (the same kind of match the fuzzy search uses). Case does not matter.
function ranges(query, text) {
    const t = text.toLowerCase();
    const words = query.toLowerCase().split(/\s+/).filter(w => w !== "");
    const out = [];
    for (const w of words) {
        const i = t.indexOf(w);
        if (i >= 0) { out.push([i, i + w.length]); continue; }
        // Letters in order, preferring the start of words.
        let ti = 0;
        const hits = [];
        for (const ch of w) {
            let f = -1;
            for (let k = ti; k < t.length; k++) {
                if (t[k] === ch && (k === 0 || " -_./".includes(t[k - 1]))) { f = k; break; }
            }
            if (f < 0) f = t.indexOf(ch, ti);
            if (f < 0) { hits.length = 0; break; }
            hits.push([f, f + 1]);
            ti = f + 1;
        }
        out.push(...hits);
    }
    return merge(out);
}

function merge(list) {
    const sorted = list.slice().sort((a, b) => a[0] - b[0]);
    const out = [];
    for (const r of sorted) {
        const last = out[out.length - 1];
        if (last && r[0] <= last[1]) last[1] = Math.max(last[1], r[1]);
        else out.push([r[0], r[1]]);
    }
    return out;
}

// StyledText for `text` with `ranges` in the colour and weight given. (The text is escaped, so file names are safe.)
function markup(text, hits, colour) {
    if (!hits || !hits.length) return escape(text);
    let out = "", at = 0;
    for (const [s, e] of merge(hits)) {
        const a = Math.max(at, Math.min(s, text.length)), b = Math.max(a, Math.min(e, text.length));
        out += escape(text.slice(at, a));
        if (b > a) out += '<font color="' + colour + '"><b>' + escape(text.slice(a, b)) + "</b></font>";
        at = b;
    }
    return out + escape(text.slice(at));
}

// How well `name` fits `query`: 3 exactly, 2 starts with it, 1 a word starts with it, 0 anything else that matched.
function quality(query, name) {
    const q = query.trim().toLowerCase(), n = name.toLowerCase();
    if (q === "") return 0;
    if (n === q) return 3;
    if (n.startsWith(q)) return 2;
    if (n.split(/[\s\-_.]+/).some(p => p.startsWith(q))) return 1;
    return 0;
}

function basename(p) { const i = p.lastIndexOf("/"); return i < 0 ? p : p.slice(i + 1); }
function dirname(p) { const i = p.lastIndexOf("/"); return i <= 0 ? "/" : p.slice(0, i); }
function extension(p) { const b = basename(p), i = b.lastIndexOf("."); return i <= 0 ? "" : b.slice(i + 1).toLowerCase(); }
// "/home/me/Documents" -> "~/Documents"
function tidy(p, home) { return home && (p === home || p.startsWith(home + "/")) ? "~" + p.slice(home.length) : p; }

const imageTypes = ["png", "jpg", "jpeg", "gif", "webp", "bmp", "svg", "avif"];
const textTypes = ["txt", "md", "markdown", "log", "json", "jsonc", "yaml", "yml", "toml", "ini", "conf", "cfg", "csv", "xml", "html", "css", "js", "mjs", "ts",
                   "qml", "py", "rs", "c", "h", "cpp", "hpp", "go", "java", "lua", "sh", "bash", "zsh", "fish", "rb", "php", "sql", "tex", "service", "desktop", "nix"];
function isImage(p) { return imageTypes.includes(extension(p)); }
function isText(p) { return textTypes.includes(extension(p)); }

function size(bytes) {
    if (bytes === undefined || bytes === null) return "";
    const units = ["B", "KB", "MB", "GB", "TB"];
    let n = bytes, i = 0;
    while (n >= 1000 && i < units.length - 1) { n /= 1000; i++; }
    return (i === 0 ? String(n) : n.toFixed(n < 10 ? 1 : 0)) + " " + units[i];
}
// mtime is Unix seconds.
function ago(mtime, now) {
    if (!mtime) return "";
    const s = Math.max(0, Math.round(now / 1000 - mtime));
    if (s < 60) return "just now";
    if (s < 3600) return Math.floor(s / 60) + " min ago";
    if (s < 86400) return Math.floor(s / 3600) + " h ago";
    if (s < 86400 * 30) return Math.floor(s / 86400) + " d ago";
    if (s < 86400 * 365) return Math.floor(s / 86400 / 30) + " mo ago";
    return Math.floor(s / 86400 / 365) + " y ago";
}
// took_us (microseconds) -> "0.9 ms"
function took(us) {
    if (us === undefined || us === null) return "";
    return us < 100000 ? (Math.round(us / 100) / 10).toFixed(1) + " ms" : Math.round(us / 1000) + " ms";
}

// A command that deserves a second Enter before it runs.
function risky(cmd) {
    return /(^|[\s;&|])(sudo|doas|rm|dd|mkfs|shred|chmod|chown|mv|kill|killall|pkill|reboot|poweroff|shutdown|systemctl|pacman|yay|paru|apt|dnf)(\s|$)|>\s*\/|:\(\)/.test(cmd);
}

// "example.com/page" or "https://..." -> a URL to open, else "".
function asUrl(text) {
    const t = text.trim();
    if (/\s/.test(t)) return "";
    if (/^https?:\/\/\S+$/i.test(t)) return t;
    if (/^(www\.)?[a-z0-9-]+(\.[a-z0-9-]+)*\.(com|org|net|io|dev|app|co|me|info|edu|gov|pk|uk|de|fr|tv|xyz|ai|so|sh)(\/\S*)?$/i.test(t)) return "https://" + t;
    return "";
}
