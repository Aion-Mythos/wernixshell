.pragma library
// Reading text from a picture of the screen with tesseract (services/Capture.qml): which languages to read, how large to
// make the picture, and the words tesseract found as text you would want to paste.

// tesseract's name of a language, its two-letter code (none: it never is a system language here), and the name to show.
var LANGUAGES = [
    ["afr", "af", "Afrikaans"], ["amh", "am", "Amharic"], ["ara", "ar", "Arabic"], ["asm", "as", "Assamese"], ["aze", "az", "Azerbaijani"], ["aze_cyrl", "", "Azerbaijani (Cyrillic)"],
    ["bel", "be", "Belarusian"], ["ben", "bn", "Bengali"], ["bod", "bo", "Tibetan"], ["bos", "bs", "Bosnian"], ["bre", "br", "Breton"], ["bul", "bg", "Bulgarian"],
    ["cat", "ca", "Catalan"], ["ceb", "", "Cebuano"], ["ces", "cs", "Czech"], ["chi_sim", "zh", "Chinese (simplified)"], ["chi_sim_vert", "", "Chinese (simplified, vertical)"],
    ["chi_tra", "", "Chinese (traditional)"], ["chi_tra_vert", "", "Chinese (traditional, vertical)"], ["chr", "", "Cherokee"], ["cos", "co", "Corsican"], ["cym", "cy", "Welsh"],
    ["dan", "da", "Danish"], ["deu", "de", "German"], ["deu_latf", "", "German (Fraktur)"], ["div", "dv", "Dhivehi"], ["dzo", "dz", "Dzongkha"],
    ["ell", "el", "Greek"], ["eng", "en", "English"], ["enm", "", "Middle English"], ["epo", "eo", "Esperanto"], ["est", "et", "Estonian"], ["eus", "eu", "Basque"],
    ["fao", "fo", "Faroese"], ["fas", "fa", "Persian"], ["fil", "tl", "Filipino"], ["fin", "fi", "Finnish"], ["fra", "fr", "French"], ["frk", "", "German (Fraktur)"], ["frm", "", "Middle French"], ["fry", "fy", "West Frisian"],
    ["gla", "gd", "Scottish Gaelic"], ["gle", "ga", "Irish"], ["glg", "gl", "Galician"], ["grc", "", "Ancient Greek"], ["guj", "gu", "Gujarati"],
    ["hat", "ht", "Haitian"], ["heb", "he", "Hebrew"], ["hin", "hi", "Hindi"], ["hrv", "hr", "Croatian"], ["hun", "hu", "Hungarian"], ["hye", "hy", "Armenian"],
    ["iku", "iu", "Inuktitut"], ["ind", "id", "Indonesian"], ["isl", "is", "Icelandic"], ["ita", "it", "Italian"], ["ita_old", "", "Old Italian"],
    ["jav", "jv", "Javanese"], ["jpn", "ja", "Japanese"], ["jpn_vert", "", "Japanese (vertical)"], ["kan", "kn", "Kannada"], ["kat", "ka", "Georgian"], ["kat_old", "", "Old Georgian"],
    ["kaz", "kk", "Kazakh"], ["khm", "km", "Khmer"], ["kir", "ky", "Kyrgyz"], ["kmr", "ku", "Kurdish"], ["kor", "ko", "Korean"], ["kor_vert", "", "Korean (vertical)"],
    ["lao", "lo", "Lao"], ["lat", "la", "Latin"], ["lav", "lv", "Latvian"], ["lit", "lt", "Lithuanian"], ["ltz", "lb", "Luxembourgish"],
    ["mal", "ml", "Malayalam"], ["mar", "mr", "Marathi"], ["mkd", "mk", "Macedonian"], ["mlt", "mt", "Maltese"], ["mon", "mn", "Mongolian"], ["mri", "mi", "Maori"], ["msa", "ms", "Malay"], ["mya", "my", "Burmese"],
    ["nep", "ne", "Nepali"], ["nld", "nl", "Dutch"], ["nor", "nb", "Norwegian"], ["oci", "oc", "Occitan"], ["ori", "or", "Odia"], ["pan", "pa", "Punjabi"], ["pol", "pl", "Polish"], ["por", "pt", "Portuguese"], ["pus", "ps", "Pashto"],
    ["que", "qu", "Quechua"], ["ron", "ro", "Romanian"], ["rus", "ru", "Russian"], ["san", "sa", "Sanskrit"], ["sin", "si", "Sinhala"], ["slk", "sk", "Slovak"], ["slv", "sl", "Slovenian"], ["snd", "sd", "Sindhi"],
    ["spa", "es", "Spanish"], ["spa_old", "", "Old Spanish"], ["sqi", "sq", "Albanian"], ["srp", "sr", "Serbian"], ["srp_latn", "", "Serbian (Latin)"], ["sun", "su", "Sundanese"], ["swa", "sw", "Swahili"], ["swe", "sv", "Swedish"], ["syr", "", "Syriac"],
    ["tam", "ta", "Tamil"], ["tat", "tt", "Tatar"], ["tel", "te", "Telugu"], ["tgk", "tg", "Tajik"], ["tha", "th", "Thai"], ["tir", "ti", "Tigrinya"], ["ton", "to", "Tongan"], ["tur", "tr", "Turkish"],
    ["uig", "ug", "Uyghur"], ["ukr", "uk", "Ukrainian"], ["urd", "ur", "Urdu"], ["uzb", "uz", "Uzbek"], ["uzb_cyrl", "", "Uzbek (Cyrillic)"], ["vie", "vi", "Vietnamese"], ["yid", "yi", "Yiddish"], ["yor", "yo", "Yoruba"]
];

function languageName(code) { return (LANGUAGES.find(l => l[0] === code) ?? [])[2] ?? code; }

// The language of a locale such as "ur_PK" or "de_AT.UTF-8", or "" when tesseract has none for it.
function ofLocale(locale) {
    const [language, ...rest] = locale.replace(/[.@].*$/, "").split(/[_-]/), more = rest.join("_");
    if (language === "zh" && /TW|HK|MO|Hant/i.test(more)) return "chi_tra";
    if (language === "sr" && (/Latn/i.test(more) || /@latin/i.test(locale))) return "srp_latn";
    if (/Cyrl|@cyrillic/i.test(locale) && (language === "uz" || language === "az")) return language === "uz" ? "uzb_cyrl" : "aze_cyrl";
    const same = { nn: "nb", no: "nb", fil: "tl", iw: "he", in: "id" }[language] ?? language;
    return same === "" ? "" : (LANGUAGES.find(l => l[1] === same) ?? [""])[0];
}

// The system's locale. Qt's name for it ("sr_RS") leaves out "@latin" and "@cyrillic", so those come from the environment.
function systemLocale(qt, all, messages, lang) {
    const set = all || messages || lang || "";
    return /@(latin|cyrillic)/i.test(set) ? set : qt;
}

// The answer of `tesseract --list-langs`: a heading, then one name a line. osd, equ and snum are not languages.
function installed(text) {
    return text.split("\n").map(l => l.trim()).filter(l => /^[A-Za-z][A-Za-z0-9_]*(\/[A-Za-z0-9_]+)?$/.test(l) && !["osd", "equ", "snum"].includes(l))
        .sort((a, b) => languageName(a).localeCompare(languageName(b)));
}

// The languages to read, best first: the chosen ones that are installed; without any, the system's language and English;
// without those, whatever there is. Never one that is not installed, tesseract refuses the lot for it.
function languages(chosen, locale, have) {
    const own = (Array.isArray(chosen) ? chosen : []).filter((c, i, all) => have.includes(c) && all.indexOf(c) === i);
    if (own.length > 0) return own;
    const usual = [ofLocale(locale), "eng"].filter((c, i, all) => have.includes(c) && all.indexOf(c) === i);
    return usual.length > 0 ? usual : have.slice(0, 1);
}

// What to install before anything can be read, or "". `programs`: the names of those that are there.
function missing(programs, have) {
    const need = ["grim", "slurp", "tesseract"].filter(p => !programs.includes(p));
    if (!programs.includes("wl-copy")) need.push("wl-clipboard");
    if (have.length === 0) need.push("tesseract-data-eng");
    return need.length === 0 ? "" : "Install " + (need.length > 1 ? need.slice(0, -1).join(", ") + " and " : "") + need[need.length - 1];
}

// How much larger the picture is made. tesseract wants letters of some 30 pixels, the screen has 10 to 15: three times as
// large reads small text without a mistake. A large area gets less, or a full screen of text would take a minute; and
// tesseract refuses pictures more than 32767 pixels wide or high.
function scale(width, height) {
    const s = Math.min(3, Math.sqrt(9e6 / (width * height)), 32000 / width, 32000 / height);
    return Math.max(Math.min(1, 32000 / Math.max(width, height)), Math.floor(s * 100) / 100);
}

// How many seconds tesseract gets before it counts as stuck: a slow computer needs half a minute for a small screen of text.
function patience(width, height) { return Math.min(180, 20 + Math.round(width * height / 40000)); }

// How tesseract looks at the picture (its --psm): as a page (3), or a small area as one block of text (6), because it finds
// no page in a word or two.
function layout(width, height) { return width * height <= 20000 ? "6" : "3"; }

function wordsOf(lines) { return lines.reduce((all, l) => { l.words.forEach(w => all.push(w)); return all; }, []); }      // not concat(...): QML takes only so many arguments
function median(list) { const s = list.slice().sort((a, b) => a - b); return s.length === 0 ? 0 : s[Math.floor(s.length / 2)]; }
var RTL = /[\u0590-\u08ff\ufb1d-\ufdff\ufe70-\ufeff]/;
var READABLE = /[^\s!-\/:-@\[-`{-~\u0080-\u00bf\u2000-\u2bff\u3000-\u303f\ufffd]/;       // anything but signs; QML does not know \p{L}

// Scripts without spaces between words, where tesseract makes a word of nearly every character. Chinese and Japanese have
// none at all. Thai, Lao, Tibetan, Burmese and Khmer have one between sentences.
var HAN = "[\\u2e80-\\u2fff\\u3000-\\u312f\\u3190-\\u9fff\\uf900-\\ufaff\\uff01-\\uff9f]|[\\ud840-\\ud88f][\\udc00-\\udfff]", SIGN = "[\u00b7\u2014\u2018\u2019\u201c\u201d\u2026]";
var THAI = "[\\u0e00-\\u0fff\\u1000-\\u109f\\u1780-\\u17ff\\u19e0-\\u19ff\\ua9e0-\\ua9ff\\uaa60-\\uaa7f]";
var UNSPACED = new RegExp(HAN + "|" + THAI), WIDE = new RegExp(HAN, "g");
var EDGES = { han: [new RegExp("(" + HAN + ")$"), new RegExp("^(" + HAN + ")")], sign: [new RegExp(SIGN + "$"), new RegExp("^" + SIGN + "|^[,.;:!?](?![A-Za-z0-9])")], thai: [new RegExp(THAI + "$"), new RegExp("^" + THAI)] };
function touching(a, b, height) {
    const ends = kind => EDGES[kind][0].test(a.text), starts = kind => EDGES[kind][1].test(b.text);
    if (ends("thai") && starts("thai")) return b.x - a.x - a.w < 0.5 * height;
    return (ends("han") && (starts("han") || starts("sign"))) || (ends("sign") && starts("han"));
}

// tesseract's table of words (its "tsv") as text. The lines stay as they are on the screen, a gap of a line becomes one
// blank line, and columns come one after the other. Code and terminals (letters of one width) keep their indents and
// columns too. Specks and icons that were taken for letters are left out: tesseract is not sure of those.
// Returns the text and how much of it there is, { text, weight }: each letter counts for how sure tesseract is of it.
function toText(tsv) {
    const lines = [];
    let key = "";
    for (const row of tsv.split("\n")) {
        const c = row.split("\t");
        if (c[0] !== "5" || c.length < 12) continue;
        const text = c.slice(11).join("\t").replace(/[\u0000-\u001f\u007f\u200e\u200f\u202a-\u202e\ufeff]/g, "").trim();
        const word = { x: +c[6], y: +c[7], w: +c[8], h: +c[9], sure: +c[10], text, letters: [...text].length };
        if (text === "" || (word.sure < 40 && !UNSPACED.test(text) && (word.letters < 3 || !READABLE.test(text)))) continue;
        const k = c.slice(1, 5).join();
        if (k !== key) { lines.push({ words: [], block: c[2] }); key = k; }
        lines[lines.length - 1].words.push(word);
    }
    const kept = lines.filter(l => {
        const letters = l.words.reduce((n, w) => n + w.letters, 0);
        l.top = Math.min(...l.words.map(w => w.y)); l.bottom = Math.max(...l.words.map(w => w.y + w.h));
        l.left = Math.min(...l.words.map(w => w.x)); l.right = Math.max(...l.words.map(w => w.x + w.w));
        return l.words.reduce((n, w) => n + w.sure * w.letters, 0) / letters >= 35;
    });
    if (kept.length === 0) return { text: "", weight: 0 };

    // Columns: a line that does not lie below the one before it starts a new one.
    const columns = [];
    for (const l of kept) {
        const last = columns[columns.length - 1], before = last?.[last.length - 1];
        const under = before && l.top + l.bottom > before.top + before.bottom && l.top > before.top;
        if (under && last.some(o => l.left < o.right && o.left < l.right)) last.push(l); else columns.push([l]);
    }
    const weight = wordsOf(kept).reduce((n, w) => n + Math.max(0, w.sure - 50) * w.letters, 0);
    return { text: columns.map(columnText).join("\n\n"), weight };
}

// The picture is read in two ways. Telling letters from the background once for the whole picture is best for even
// colours; doing it bit by bit is best for a dark side bar beside a light page, or text on a wallpaper. The one that
// found more wins. (Light text on dark needs no help: tesseract turns it round itself.)
var WAYS = ["0", "1"];        // tesseract's thresholding_method
function best(tsvs) { return tsvs.map(toText).reduce((a, b) => b.weight > a.weight * 1.05 ? b : a).text; }

function columnText(lines) {
    const height = median(lines.map(l => l.bottom - l.top)), middle = l => (l.top + l.bottom) / 2;
    const steps = lines.slice(1).map((l, i) => middle(l) - middle(lines[i])).sort((a, b) => a - b);
    const step = steps[Math.floor(steps.length / 4)] ?? 0;
    const cell = cellWidth(lines), left = lines.reduce((x, l) => Math.min(x, l.left), Infinity);
    let out = "";
    lines.forEach((l, i) => {
        if (i > 0) {
            const gap = l.top - lines[i - 1].bottom;
            out += gap > height && (steps.length < 2 ? gap > 1.8 * height : middle(l) - middle(lines[i - 1]) > 1.6 * step) ? "\n\n" : "\n";
        }
        if (cell > 0) out += " ".repeat(Math.max(0, Math.round((l.left - left) / cell)));
        l.words.forEach((w, j) => {
            const before = l.words[j - 1];
            if (before && !touching(before, w, l.bottom - l.top)) out += " ".repeat(cell === 0 ? 1 : Math.max(1, Math.round((w.x - before.x) / cell) - before.letters - (before.text.match(WIDE) ?? []).length));
            out += w.text;
        });
    });
    return out;
}

// The width of a character when they are all as wide (code, a terminal), else 0. A word is a little narrower than its
// characters because the first and last do not fill their places.
function cellWidth(lines) {
    if (lines.some(l => l.words.some(w => RTL.test(w.text)))) return 0;
    const long = wordsOf(lines).filter(w => w.letters >= 4 && !UNSPACED.test(w.text)), widths = long.map(w => w.w / (w.letters - 0.2));
    const usual = median(widths);
    return widths.length >= 4 && long.some(w => w.letters !== long[0].letters) && widths.filter(w => Math.abs(w - usual) < 0.07 * usual).length >= 0.8 * widths.length ? usual : 0;
}

// The first words, on one line, for the message. Not cut in the middle of a word unless it is a very long one.
function firstWords(text) {
    const all = text.replace(/\s+/g, " ").trim();
    if (all.length <= 80) return all;
    const cut = all.slice(0, 80), space = cut.lastIndexOf(" ");
    return (space > 40 ? cut.slice(0, space) : cut.replace(/[\ud800-\udbff]$/, "")) + "…";
}
