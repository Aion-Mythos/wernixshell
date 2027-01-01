// Run: node tests/screen-text.test.mjs
// Copying text from the screen (utils/ScreenText.js): the languages, the size of the picture, and tesseract's table of
// words as lines, blank lines, columns and indents, without the junk.
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import assert from "node:assert/strict";

const d = mkdtempSync(tmpdir() + "/w-");
writeFileSync(d + "/m.mjs", readFileSync("utils/ScreenText.js", "utf8").replace(/^\.pragma.*$/m, "")
    + "\nexport {LANGUAGES, languageName, ofLocale, systemLocale, layout, installed, languages, missing, scale, patience, toText, best, firstWords}");
const S = await import(d + "/m.mjs");

// ---------- languages ----------
const codes = S.LANGUAGES.map(l => l[0]), twos = S.LANGUAGES.map(l => l[1]).filter(c => c !== "");
assert.equal(new Set(codes).size, codes.length, "each language once");
assert.equal(new Set(twos).size, twos.length, "a system language leads to one of them");
// What the shell has: the name Qt gives, which is without a script, and the environment for "@latin" and "@cyrillic".
const system = (qt, all, messages, lang) => S.ofLocale(S.systemLocale(qt, all, messages, lang));
assert.deepEqual(["ur_PK", "en_GB", "de_AT", "zh_CN", "zh_SG", "zh_TW", "zh_HK", "nb_NO", "nn_NO", "sr_RS", "uz_UZ", "ca_ES", "C", "tlh_US"].map(n => system(n, null, null, n + ".UTF-8")),
                 ["urd", "eng", "deu", "chi_sim", "chi_sim", "chi_tra", "chi_tra", "nor", "nor", "srp", "uzb", "cat", "", ""]);
assert.equal(system("sr_RS", null, null, "sr_RS@latin"), "srp_latn");
assert.equal(system("sr_RS", "", "sr_RS.UTF-8@latin", "de_DE.UTF-8"), "srp_latn");
assert.equal(system("uz_UZ", null, "", "uz_UZ@cyrillic"), "uzb_cyrl");
assert.equal(system("az_AZ", "az_AZ@cyrillic", null, "en_US.UTF-8"), "aze_cyrl");
assert.equal(system("de_DE", "de_DE.UTF-8", null, "sr_RS@latin"), "deu", "the first that is set counts");
assert.equal(system("ca_ES", null, null, "ca_ES@valencia"), "cat");
assert.equal(system("de_DE", null, null, "de_DE@euro"), "deu");
assert.equal(system("en_US", null, null, "en_US@latin"), "eng");

assert.deepEqual(S.installed('List of available languages in "/usr/share/tessdata/" (5):\nurd\neng\nosd\nequ\nscript/Latin\n\n-x\na;b\n'), ["eng", "script/Latin", "urd"], "names only, in the order they are shown");
assert.deepEqual(S.installed("Error opening data file /usr/share/tessdata/eng.traineddata"), []);
assert.equal(S.languageName("urd"), "Urdu");
assert.equal(S.languageName("xyz"), "xyz");

const have = ["deu", "eng", "urd"];
assert.deepEqual(S.languages([], "ur_PK", have), ["urd", "eng"], "the system's language, then English");
assert.deepEqual(S.languages([], "en_GB", have), ["eng"]);
assert.deepEqual(S.languages([], "fr_FR", have), ["eng"], "English when the system's is not installed");
assert.deepEqual(S.languages([], "fr_FR", ["deu"]), ["deu"], "whatever there is");
assert.deepEqual(S.languages(["deu", "fra", "deu"], "ur_PK", have), ["deu"], "only installed ones, once");
assert.deepEqual(S.languages(["fra", "eng; rm -rf ~", "--help"], "ur_PK", have), ["urd", "eng"], "a choice with nothing usable in it is no choice");
for (const odd of [null, undefined, "deu", 5, { a: 1 }]) assert.deepEqual(S.languages(odd, "C", have), ["eng"]);
assert.deepEqual(S.languages([], "C", []), []);

const all = ["grim", "slurp", "tesseract", "wl-copy"];
assert.equal(S.missing(all, ["eng"]), "");
assert.equal(S.missing(["grim", "slurp", "wl-copy"], []), "Install tesseract and tesseract-data-eng");
assert.equal(S.missing(all, []), "Install tesseract-data-eng");
assert.equal(S.missing([""], []), "Install grim, slurp, tesseract, wl-clipboard and tesseract-data-eng");

// ---------- the picture ----------
assert.equal(S.scale(300, 200), 3);
for (const [w, h] of [[1920, 1080], [3840, 2160], [20, 1080], [30000, 40], [60000, 50], [5, 5]]) {
    const s = S.scale(w, h);
    assert.ok(s > 0 && s <= 3 && w * s <= 32767 && h * s <= 32767, `${w}x${h} at ${s} is a size tesseract takes`);
    assert.ok(s >= 1 || w > 32000, "never smaller than the screen without need");
}
assert.ok(S.scale(1920, 1080) > 1.8 && S.scale(1920, 1080) < 2.5);
assert.equal(S.patience(300, 200), 22);
assert.equal(S.patience(9000, 9000), 180);
assert.deepEqual([[20, 20], [300, 30], [90, 100]].map(a => S.layout(...a)), ["6", "6", "6"], "a word or two is one block: tesseract finds no page in it");
assert.deepEqual([[400, 200], [170, 200], [1280, 720]].map(a => S.layout(...a)), ["3", "3", "3"]);

// ---------- words to text ----------
// A line of words: [x, text, how sure (95)], 10 pixels a character and 20 high.
const head = "level\tpage_num\tblock_num\tpar_num\tline_num\tword_num\tleft\ttop\twidth\theight\tconf\ttext\n";
const table = lines => head + lines.map(({ y, words, block = 1, width }, n) => `4\t1\t${block}\t1\t${n}\t0\t0\t${y}\t9\t20\t-1\t\n`
    + words.map(([x, text, sure = 95], i) => [5, 1, block, 1, n, i + 1, x, y, Math.round(width?.[i] ?? text.length * 10 - 2), 20, sure, text].join("\t")).join("\n")).join("\n") + "\n\f";
const text = lines => S.toText(table(lines)).text;

assert.equal(S.toText("").text, "");
assert.equal(S.toText(head).text, "");
assert.equal(text([{ y: 0, words: [[0, "Hello"], [60, "there"]] }]), "Hello there");
// Letters of different widths: one space between words, no indent.
const prose = (y, x, more) => ({ y, words: [[x, "Battery"], [x + 90, "will"], [x + 130, "last"]], width: [80, 24, 33], ...more });
assert.equal(text([prose(0, 0), prose(30, 40), prose(60, 0), prose(120, 0), prose(150, 0)]),
             "Battery will last\nBattery will last\nBattery will last\n\nBattery will last\nBattery will last", "lines stay lines, a gap of a line is one blank line");
assert.equal(text([prose(0, 0), prose(60, 0), prose(120, 0)]), "Battery will last\nBattery will last\nBattery will last", "a widely spaced list has no blank lines");
assert.equal(text([prose(0, 0), prose(400, 0)]), "Battery will last\n\nBattery will last");
assert.equal(text([prose(0, 0), prose(30, 0), prose(0, 400, { block: 2 }), prose(30, 400, { block: 2 })]),
             "Battery will last\nBattery will last\n\nBattery will last\nBattery will last", "columns one after the other");
// Letters of one width: code keeps its indent and a terminal its columns.
assert.equal(text([{ y: 0, words: [[100, "while"], [160, "true:"]] }, { y: 30, words: [[140, "print(line)"]] }, { y: 60, words: [[180, "continue"]] }]),
             "while true:\n    print(line)\n        continue");
assert.equal(text([{ y: 0, words: [[0, "hyprland.lua"], [150, "4096"]] }, { y: 30, words: [[0, "hypr"], [150, "1024"]] }]), "hyprland.lua   4096\nhypr           1024");
// Junk: unsure specks go, an unsure word in a sure line stays, a line nobody can be sure of goes.
assert.equal(text([{ y: 0, words: [[0, "©)", 20], [40, "Settings"], [140, "©", 90]] }]), "Settings ©");
assert.equal(text([{ y: 0, words: [[0, "Meeting"], [90, "14Yanuary", 5], [200, "tomorrow"]] }]), "Meeting 14Yanuary tomorrow");
assert.equal(text([{ y: 0, words: [[0, "yerser", 3], [90, "Gale", 30]] }]), "");
assert.equal(text([{ y: 0, words: [[0, " ", 95]] }]), "", "an empty box");
// Right to left: the order is tesseract's, the marks it adds go, the joiner that is part of a word stays.
assert.equal(text([{ y: 0, words: [[300, "پاکستان\u200f"], [200, "می\u200cخواهم"], [90, "\u200eWi-Fi"]] }]), "پاکستان می\u200cخواهم Wi-Fi");
assert.equal(text([{ y: 0, words: [[0, "a\u0007b\u001b[2Jcd"]] }]), "ab[2Jcd", "no control characters");

const many = Array.from({ length: 50000 }, (_, i) => ({ y: i * 30, words: [[0, "word" + i]] })), start = Date.now();
assert.equal(text(many).split("\n").length, 50000, "a huge text");
assert.ok(Date.now() - start < 3000, "and quickly");

// Chinese, Japanese and Thai: rows as tesseract gives them. It makes a word of nearly every character; only the spaces
// that are on the screen may come out.
const rows = (...lines) => S.toText(head + lines.map((l, n) => l.split(" ").map((w, i) => { const [x, y, wd, h, sure, t] = w.split("|"); return [5, 1, 1, 1, n, i, x, y, wd, h, sure, t].join("\t"); }).join("\n")).join("\n")).text;
assert.equal(rows("13|17|87|43|96.9|今天 117|17|27|44|96.7|的 166|17|50|44|93.1|会 239|17|22|44|92.6|议 282|18|20|40|87.2|改 526|18|69|42|92.9|开始 601|48|11|12|93|。",
                  "12|74|44|44|95.7|请 75|73|25|44|96.9|大 113|72|31|46|96.4|家 390|68|91|60|93.3|材料 482|105|7|12|77.7|， 507|75|105|42|92.6|谢"), "今天的会议改开始。\n请大家材料，谢");
assert.equal(rows("14|14|111|40|96.9|今日 125|9|40|60|97|の 165|13|55|42|93.2|会 220|9|40|60|12|議 260|16|19|36|97|は 420|13|25|42|88.9|三 869|42|13|12|30|。"), "今日の会議は三。", "an unsure character is a character, not a speck");
assert.equal(rows("0|10|90|40|95|打开 110|10|200|40|95|Settings 330|10|40|40|95|可 400|10|40|40|95|以"), "打开 Settings 可以", "the spaces around a Latin word stay");
assert.equal(rows("0|10|20|40|95|“ 30|10|40|40|95|你 80|10|40|40|95|好 130|10|20|40|95|” 160|10|40|40|95|他"), "“你好”他");
assert.equal(rows("0|10|80|40|95|近日 90|40|10|12|90|, 130|10|60|40|95|国家 210|10|90|40|95|.bashrc"), "近日, 国家 .bashrc", "a comma read as a Latin one belongs to the word before it");
assert.equal(rows("0|10|80|40|95|설정을 110|10|80|40|95|여세요"), "설정을 여세요", "Korean has spaces");
assert.equal(rows("15|34|21|26|92.6|ก 39|34|15|26|92.3|า 59|34|18|27|96.8|ร 130|35|35|37|30|ชุ 200|35|13|26|96.9|น"), "การ ชุ น", "Thai: a gap of half a line is a space");
assert.equal(rows("0|30|50|40|95|ລາວ 55|30|50|40|95|ລາວ 130|30|50|40|95|ລາວ", "0|90|50|40|95|ខ្មែរ 55|90|50|40|95|ខ្មែរ", "0|150|50|40|95|မြန် 55|150|50|40|95|မာ"), "ລາວລາວ ລາວ\nខ្មែរខ្មែរ\nမြန်မာ");
// In a terminal a Chinese character is two cells wide, and still nothing comes between two of them.
assert.equal(rows("0|0|78|20|95|drwxr-xr 100|0|38|20|95|4096 160|0|38|20|95|下载 200|0|38|20|95|文件", "0|30|98|20|95|-rw-r--r-- 120|30|38|20|95|1024 180|30|38|20|95|a.md"), "drwxr-xr  4096  下载文件\n-rw-r--r--  1024  a.md");
assert.ok(!/^ /m.test(rows("60|0|160|40|95|今天下午 0|0|0|0|0|", "0|60|240|40|95|请大家提前准", "0|120|160|40|95|打开设置", "0|180|200|40|95|更改语言吧")), "Chinese prose is not code");

// ---------- two ways of reading ----------
const little = table([{ y: 0, words: [[0, "Settings"]] }]), more = table([{ y: 0, words: [[0, "Settings"], [90, "Search"]] }]), noise = table([{ y: 0, words: [[0, "xqzzgh", 41], [90, "kkwqpsdfgh", 42], [200, "wwqsdfghjkl", 40]] }]);
assert.equal(S.best([little, more]), "Settings Search");
assert.equal(S.best([more, little]), "Settings Search");
assert.equal(S.best([little, noise]), "Settings", "sure words beat a lot of unsure ones");
assert.equal(S.best([head, head]), "");
assert.equal(S.best([little]), "Settings");

// ---------- the message ----------
assert.equal(S.firstWords("  One\n\ntwo   three "), "One two three");
const long = S.firstWords("word ".repeat(100));
assert.ok(long.length <= 81 && long.endsWith("word…"));
assert.ok(S.firstWords("x".repeat(500)).length === 81);
assert.ok(!/[\ud800-\udbff]…/.test(S.firstWords("a" + "😀".repeat(100))), "no half character");
console.log("ok screen text");
