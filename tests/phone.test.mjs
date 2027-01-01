// Run: node tests/phone.test.mjs
// The phone link (KDE Connect): what the shell makes of the daemon's answers. Everything in them comes from another device.
import { readFileSync, writeFileSync, mkdtempSync, mkdirSync, chmodSync } from "node:fs";
import { execFileSync, spawnSync } from "node:child_process";
import { tmpdir } from "node:os";
const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
writeFileSync(p, readFileSync("utils/Phone.js", "utf8").replace(/^\.pragma.*$/m, "")
    + "\nexport { clean, percent, read, heard, nothing, phones, chosen, icon, status, key, trusted, fileUrl, pathOf, folder, warning, isId, failure, keep, pairFailed, later }");
const P = await import(p);
const is = (got, want, m) => { if (JSON.stringify(got) !== JSON.stringify(want)) throw new Error(`FAIL ${m}: ${JSON.stringify(got)}, not ${JSON.stringify(want)}`); };

// Names: plain, on one line, bounded. No mark-up (a Label would draw it), no control or direction characters.
is(P.clean("Pixel 9", 40), "Pixel 9", "a name");
is(P.clean("<b>Bold</b><img src='http://x/'>", 40), "bBold/bimg src='http://x/'", "no mark-up is left");
is(P.clean("a\u0000b\n\tc\u202Ed\u2066e\u200F", 40), "ab cde", "control and direction characters");
is(P.clean("x".repeat(500), 40).length, 40, "bounded");
is([...P.clean("\u{1F4F1}".repeat(60), 40)].length, 40, "an emoji is not cut in half");
is([P.clean(null, 9), P.clean({ a: 1 }, 9), P.clean(7, 9)], ["", "", ""], "only text");

is([0, 55, 100].map(P.percent), [0, 55, 100], "charge");
is([-1, 101, 1e9, "55", null, NaN, 5.5].map(P.percent), [-1, -1, -1, -1, -1, -1, -1], "anything else is unknown");
is(["abc_123", "a".repeat(64)].map(P.isId), [true, true], "ids");
is(["", "a/b", "../x", "a b", "-x", "a".repeat(65), 5, "é"].some(P.isId), false, "not an id");

// What utils/phone.sh prints: "<what> <id or -> <busctl's JSON>".
const v = (type, data) => ({ type, data });
const all = (o) => JSON.stringify(v("a{sv}", [o]));
const dev = (name, more = {}) => all({ name: v("s", name), type: v("s", "phone"), isReachable: v("b", true), isPaired: v("b", true), pairState: v("i", 3),
    verificationKey: v("s", "Pairing is not in progress"), ...more });
const plugins = (...l) => JSON.stringify(v("as", [l]));
const said = [
    "installed - 1", 'name - {"type":"s","data":["my-pc"]}', "running - 1",
    "device p1 " + dev("Pixel 9"), "plugins p1 " + plugins("kdeconnect_battery", "kdeconnect_share", "kdeconnect_findmyphone", "kdeconnect_mousepad"),
    "battery p1 " + all({ charge: v("i", 64), isCharging: v("b", true) }),
    "signal p1 " + all({ cellularNetworkType: v("s", "5G"), cellularNetworkStrength: v("i", 3) }),
    "device l1 " + dev("Laptop", { type: v("s", "laptop") }),
    "device n1 " + dev("New one", { isPaired: v("b", false), pairState: v("i", 2), verificationKey: v("s", "1A2B3C4D") }),
    "device bad/id " + dev("No"), "device x9 {broken", "device x8 " + JSON.stringify(v("s", ["what"])), "nonsense", "",
].join("\n");
const s = P.read(said);
is([s.installed, s.running, s.name], [true, true, "my-pc"], "the daemon");
is(s.devices.map(x => x.id), ["p1", "l1", "n1"], "only what can be read");
is(s.devices[0], { id: "p1", name: "Pixel 9", type: "phone", reachable: true, paired: true, pairing: "", key: "",
    can: { ring: true, send: true, clipboard: false, browse: false }, charge: 64, charging: true, strength: 3, network: "5G" }, "a phone");
is([s.devices[2].pairing, s.devices[2].key], ["asked", "1A2B 3C4D"], "it asks to pair, with the key in two groups");
is(P.read("").devices, [], "nothing said");
is(P.read("installed - 1").running, false, "installed, not running");
is(P.read("running - 1\ndevice a " + dev("")).devices[0].name, "Unnamed device", "no name");
is(P.read("running - 1\ndevice a " + dev("A", { type: v("s", "toaster") })).devices[0].type, "unknown", "no such type");
is(P.read("running - 1\ndevice a " + dev("A", { isPaired: v("s", "true"), isReachable: v("i", 1) })).devices.map(x => [x.paired, x.reachable]), [[false, false]], "wrong types are no");
is(P.read("running - 1\n" + Array.from({ length: 200 }, (_, i) => "device d" + i + " " + dev("N" + i)).join("\n")).devices.length, 30, "bounded");
is(P.read("running - 1\ndevice a " + dev("A") + "\ndevice a " + dev("B")).devices.map(x => x.name), ["B"], "each once");
is(P.read("running - 1\ndevice __proto__ " + dev("A") + "\nbattery constructor " + all({ charge: v("i", 5) })).devices.map(x => x.id), ["__proto__"], "odd ids do no harm");
// a phone that is away offers nothing, whatever was said about it
is(P.read("running - 1\ndevice a " + dev("A", { isReachable: v("b", false) }) + "\nplugins a " + plugins("kdeconnect_share") + "\nbattery a " + all({ charge: v("i", 5), isCharging: v("b", false) })).devices
    .map(x => [x.can.send, x.charge]), [[false, -1]], "away");
is([P.key("1a2b3c4d"), P.key("<b>x</b>"), P.key(""), P.key("ABCDEF12"), P.key("Pairing is not in progress")], ["1A2B 3C4D", "", "", "ABCD EF12", ""], "keys");
is(P.read("running - 1\ndevice a " + dev("A", { isPaired: v("b", false), pairState: v("i", 1), verificationKey: v("s", "ABCDEF12") })).devices.map(x => x.pairing + x.key), ["waitingABCD EF12"], "we asked");
is(P.read("running - 1\ndevice a " + dev("A", { isPaired: v("b", false), pairState: v("i", 0), verificationKey: v("s", "ABCDEF12") })).devices.map(x => x.pairing + x.key), [""], "no key while nobody pairs");

// Signals: a battery or signal report changes the state, the rest means "read again".
const sig = (path, iface, member, data, sender) => JSON.stringify({ type: "signal", path, interface: iface, member, sender: sender ?? ":1.9", payload: { type: "", data } });
const D = "/modules/kdeconnect/devices/", I = "org.kde.kdeconnect.device";
let r = P.heard(s, sig(D + "p1/battery", I + ".battery", "refreshed", [false, 63]));
is([r.again, r.state.devices[0].charge, r.state.devices[0].charging, s.devices[0].charge], [false, 63, false, 64], "the battery, in a new object");
is(P.heard(r.state, sig(D + "p1/battery", I + ".battery", "refreshed", [false, 63])).state === r.state, true, "no change");
r = P.heard(s, sig(D + "p1/battery", I + ".battery", "refreshed", ["yes", 1e9]));
is([r.state.devices[0].charge, r.state.devices[0].charging], [-1, false], "nonsense is unknown");
is(P.heard(s, sig(D + "p1/connectivity_report", I + ".connectivity_report", "refreshed", ["LTE<b>", 9])).state.devices[0].strength, -1, "signal");
is(P.heard(s, sig(D + "nobody/battery", I + ".battery", "refreshed", [false, 63])), { state: s, again: true, failed: null, gone: false }, "a stranger's battery");
for (const m of ["reachableChanged", "pairStateChanged", "pluginsChanged", "nameChanged", "typeChanged"]) is(P.heard(s, sig(D + "p1", I, m, [])).again, true, m);
for (const m of ["deviceAdded", "deviceRemoved", "deviceVisibilityChanged", "pairingRequestsChanged", "deviceListChanged"]) is(P.heard(s, sig("/modules/kdeconnect", "org.kde.kdeconnect.daemon", m, ["p1"])).again, true, m);
is(P.heard(s, sig(D + "p1/mpris", I + ".mprisremote", "propertiesChanged", [])).again, false, "other plugins' chatter is not read again");
is(P.heard(s, sig(D + "n1", I, "pairingFailed", ["Timed out"])).failed, { id: "n1", why: "Timed out" }, "pairing failed");
is(P.heard(s, sig(D + "n1", I, "pairingFailed", ["<a href='x'>" + "z".repeat(900)])).failed.why.length, 120, "its reason is bounded");
is(P.heard(s, "not json"), { state: s, again: false, failed: null, gone: false }, "not JSON");
is(P.heard(s, "null").again, false, "null");
const owner = (name, was, now) => sig("/org/freedesktop/DBus", "org.freedesktop.DBus", "NameOwnerChanged", [name, was, now], "org.freedesktop.DBus");
r = P.heard(s, owner("org.kde.kdeconnect", ":1.9", ""));
is([r.gone, r.again, r.state.running, r.state.devices.length, r.state.installed], [true, false, false, 0, true], "the daemon is gone");
r = P.heard(s, owner("org.kde.kdeconnect", "", ":1.12"));
is([r.gone, r.again], [false, true], "it is back");
is(P.heard(s, owner("org.other", ":1.4", "")).state === s, true, "another program");

// Which phones: paired ones, those in reach first; a laptop is not a phone. The chosen one stays while it is there.
const mk = (id, name, more = {}) => ({ ...s.devices[0], id, name, ...more });
const three = { ...s, devices: [mk("c", "Zed"), mk("b", "Old", { reachable: false }), mk("a", "Alf"), mk("l", "Lap", { type: "laptop" }), mk("t", "Tab", { type: "tablet" }), mk("u", "New", { paired: false })] };
is(P.phones(three).map(x => x.id), ["a", "t", "c", "b"], "order");
is([P.chosen(P.phones(three), "").id, P.chosen(P.phones(three), "c").id, P.chosen(P.phones(three), "gone").id, P.chosen([], "c")], ["a", "c", "a", null], "choice");
is(P.chosen(P.phones(three), "b").id, "b", "the chosen one, also while it is away");
// The phone things go to stays the same one: the last used, or the only one. Another is taken only when it is no longer paired.
const list = P.phones(three);
is([P.keep("c", list), P.keep("b", list)], ["c", "b"], "it stays, also out of reach and with others that sort first");
is([P.keep("", list), P.keep("gone", list), P.keep("", [])], ["a", "a", ""], "none yet, or not paired any more");
const away = list.map(x => ({ ...x, reachable: false }));
is([P.keep("", away), P.keep("", away.slice(1, 2)), P.keep("gone", away)], ["", "t", ""], "no guess among several out of reach");
is(P.chosen(list, "gone", true), null, "while the popout is open no other phone takes the place of the one shown");

// A phone that did not answer is still paired: only a complete answer says that there is none.
is(s.whole, false, "no end, so cut short");
const part = P.read("installed - 1\nrunning - 1\nexpect p1 1\nexpect p2 1\ndevice p2 " + dev("B") + "\nend - 1", s);
is([part.whole, part.devices.map(x => x.id)], [false, ["p2", "p1"]], "one did not answer: as it was");
is(part.devices[1], s.devices[0], "with all that was known");
is(P.read("installed - 1\nrunning - 1\nexpect p2 1\ndevice p2 " + dev("B") + "\nend - 1", s), { ...P.read("running - 1\ndevice p2 " + dev("B")), installed: true, whole: true }, "all answered: who is not named is gone");
is(P.read("installed - 1\nrunning - 1\nend - 1", s).whole, true, "no devices at all");

// Pairing that you refused or cancelled yourself is no failure, though the daemon reports it as one.
is(P.pairFailed({}, {}, { id: "n1", why: "Timed out" }, 1000), { n1: "Timed out" }, "a real one");
is(P.pairFailed({ n2: "x" }, { n1: 1000 }, { id: "n1", why: "Cancelled by user" }, 2000), { n2: "x" }, "refused here");
is(P.pairFailed({}, { n1: 1000 }, { id: "n1", why: "Timed out" }, 60000), { n1: "Timed out" }, "long ago");
is(P.pairFailed({}, {}, { id: "n1", why: "" }, 0), { n1: "It did not work" }, "no reason");

// One thing at a time: what comes meanwhile waits. Only files are worth doing twice.
const job = (what, ...args) => ({ what, args });
is([P.later([], job("browse", "a"), job("send", "a", "/x")), P.later([job("send", "a", "/x")], job("browse", "a"), job("send", "a", "/x"))], [true, true], "files always");
is([P.later([], job("ring", "a"), job("ring", "a")), P.later([job("ring", "a")], job("browse", "a"), job("ring", "a")), P.later([], job("browse", "a"), job("ring", "a"))], [false, false, true], "a double click is one");

is(["phone", "tablet", "laptop", "desktop", "tv", "unknown"].map(P.icon), ["smartphone", "smartphone", "laptop", "computer", "tv", "devices"], "icons");
is(P.status(s.devices[0]), "64%, charging · 5G, signal 3 of 4", "status");
is(P.status({ ...s.devices[0], charging: false, strength: -1, network: "" }), "64%", "battery only");
is(P.status({ ...s.devices[0], charge: -1, strength: 0, network: "" }), "Signal 0 of 4", "signal only");
is(P.status({ ...s.devices[0], charge: -1, strength: -1 }), "In reach", "nothing known");
is(P.status({ ...s.devices[0], reachable: false }), "Out of reach", "away");

// Is there a paired phone? From the daemon's own file, so that it need not be started to find out.
is(P.trusted("[abc123]\ncertificate=\"-----BEGIN\\n\"\nname=Pixel\nprotocolVersion=8\ntype=phone\n"), true, "a phone");
is(P.trusted("[abc123]\nname=Pixel\n"), true, "no type is a phone: older versions");
is([P.trusted("[abc123]\nname=Lap\ntype=laptop\n"), P.trusted(""), P.trusted("[General]\nversion=1\n"), P.trusted(undefined)], [false, false, false, false], "no phone");
is(P.trusted("[l]\nname=L\ntype=laptop\n\n[p]\nname=P\ntype=phone\n"), true, "a laptop and a phone");

// Files go to the daemon as addresses.
is(P.fileUrl("/home/u/a b#1%20?ü&=.txt"), "file:///home/u/a%20b%231%2520%3F%C3%BC%26%3D.txt", "odd names");
is([P.fileUrl("a.txt"), P.fileUrl(""), P.fileUrl("/x\ud800y"), P.fileUrl(null)], ["", "", "", ""], "not a path");
is(P.pathOf("file:///home/u/a%20b%231%2520%3F%C3%BC.txt"), "/home/u/a b#1%20?ü.txt", "and back");
is([P.pathOf("/plain/a b%20"), P.pathOf("http://x/y"), P.pathOf("file:///%zz"), P.pathOf("file://host/x"), P.pathOf("rel")], ["/plain/a b%20", "", "", "", ""], "only files here");

// Where received files go.
is(P.folder("[General]\nincoming_path=/data/in\n", "/home/u", "/home/u/Downloads", "Pixel"), "/data/in", "chosen");
is(P.folder("[General]\nincoming_path=~/Phone/%1\n", "/home/u", "/home/u/Downloads", "Pixel"), "/home/u/Phone/Pixel", "home and name");
is(P.folder("[General]\nincoming_path=~/%1\n", "/home/u", "/home/u/Downloads", "../../etc"), "/home/u/Downloads", "a name is no way out");
is(P.folder("", "/home/u", "/home/u/Downloads", "Pixel"), "/home/u/Downloads", "the usual one");
is(P.folder("incoming_path=relative", "/home/u", "", "Pixel"), "/home/u/Downloads", "never a relative one");
is(P.folder('[General]\nincoming_path="/a, b/\\xfc"\n', "/home/u", "/home/u/D", "P"), "/a, b/\u00fc", "as QSettings writes it");

// The low battery toast: once at 15%, once more at 5%, and again only after a charge.
let w = {};
const warn = (charge, charging = false, reachable = true) => P.warning(w, { id: "p", charge, charging, reachable });
is([warn(40), warn(15), warn(14), warn(5), warn(4), warn(-1), warn(4)], [false, true, false, true, false, false, false], "going down");
is([warn(6, true), warn(6), warn(6)], [false, true, false], "after a charge");
w = {}; is([warn(3), warn(3)], [true, false], "one toast, not two, when it is already empty");
w = {}; is([warn(3, false, false), warn(30), warn(15)], [false, false, true], "not while it is away");

is([P.failure("busctl: Call failed: Unknown object '/x'\n"), P.failure("first\nInstall sshfs to see its files.\n"), P.failure("")],
   ["The phone is out of reach.", "Install sshfs to see its files.", "KDE Connect did not answer."], "why it did not work");

// The script, with a stand-in for busctl that writes down what it was asked.
const bin = d + "/bin", log = d + "/log"; mkdirSync(bin);
writeFileSync(bin + "/busctl", `#!/bin/sh
for a; do printf '%s\\037' "$a" >>'${log}'; done; echo >>'${log}'
case "$*" in *"devices/$DEAD "*GetAll*) exit 1;; *get-property*verificationKey*) printf '{"type":"i","data":%s}\\n{"type":"s","data":"%s"}\\n' "$STATE" "$KEY";; *get-property*) printf '{"type":"i","data":%s}\\n' "$STATE";; *ListActivatable*) echo '{"type":"as","data":[["org.kde.kdeconnect"]]}';;
*NameHasOwner*) echo '{"type":"b","data":[true]}';; *" devices "*) echo '{"type":"as","data":[["p1","bad-id","$(touch x)","p2"]]}';;
*GetAll*) echo '{"type":"a{sv}","data":[{}]}';; *loadedPlugins*) echo '{"type":"as","data":[["kdeconnect_battery"]]}';; esac\n`);
chmodSync(bin + "/busctl", 0o755);
const run = (args, env = {}) => { writeFileSync(log, ""); const r = spawnSync("sh", ["utils/phone.sh", ...args], { env: { ...process.env, PATH: bin + ":" + process.env.PATH, ...env }, encoding: "utf8" });
    return { ...r, calls: readFileSync(log, "utf8").split("\n").filter(x => x).map(l => l.split("\x1f").slice(0, -1)) }; };
let o = run(["read", "no"]);
is(P.read(o.stdout).devices.map(x => x.id), ["p1", "p2"], "ids that are none are left out");
is(o.calls.every(c => c.includes("--auto-start=no")), true, "reading does not start the daemon");
is(run(["read", "yes"]).calls.some(c => c.includes("--auto-start=yes")), true, "unless asked to");
const odd = [d + "/a b.txt", d + "/-n#%1ü.txt"]; odd.forEach(f => writeFileSync(f, "x"));
o = run(["send", "p1", ...odd, d + "/gone", d].flatMap((a, i) => i < 2 ? [a] : [a, P.fileUrl(a)]));
is(o.calls[0].slice(-3), ["2", ...odd.map(P.fileUrl)], "only files, encoded, as arguments");
is([o.status, o.stdout.trim()], [0, "2"], "how many went");
is(run(["send", "p1", d + "/gone", "file:///gone"]).status !== 0, true, "nothing to send");
is(run(["pair", "p1"], { STATE: "0" }).calls.at(-1).at(-1), "requestPairing", "asks to pair");
is(run(["pair", "p1"], { STATE: "2" }).calls.some(c => c.includes("requestPairing")), false, "never says yes to a request that came in meanwhile");
is([run(["pair", "p1"], { STATE: "2" }).stderr.trim(), run(["pair", "p1"], { STATE: "1" }).stderr.trim()], ["It asks to pair already. Compare the key.", "It was asked already. Accept on the device."], "and says why");
// Accept only with the key that was on the screen.
const accept = (key, KEY, STATE = "2") => { const r = run(["accept", "p1", key], { KEY, STATE }); return [r.calls.some(c => c.includes("acceptPairing")), r.status]; };
is(accept("1A2B 3C4D", "1a2b3c4d"), [true, 0], "the same key");
is([accept("1A2B 3C4D", "99999999"), accept("", "1A2B3C4D"), accept("1A2B 3C4D", "1A2B3C4D", "0"), accept("1A2B 3C4D", "1A2B3C4D", "1"), accept("", ""), accept("*", "1A2B3C4D")].map(x => x[0]), [false, false, false, false, false, false], "another key, none, or nobody asks");
is(accept("1A2B 3C4D", "Pairing is not in progress", "3"), [false, 0], "a second click, when it is paired, is no failure");
is(run(["accept", "p1", "1A2B 3C4D"], { KEY: "99999999", STATE: "2" }).stderr.trim(), "It asks with another key now. Compare it again.", "and says so");
// KDE Connect itself tries for 10 seconds to reach the phone's files.
writeFileSync(bin + "/sshfs", "#!/bin/sh\n"); chmodSync(bin + "/sshfs", 0o755);
is(run(["browse", "p1"], { XDG_RUNTIME_DIR: d }).calls.find(c => c.includes("mountAndWait")).includes("--timeout=15"), true, "time for a slow phone");
o = run(["read", "no"], { DEAD: "p2" });
is([P.read(o.stdout).whole, P.read(run(["read", "no"]).stdout).whole], [false, true], "a phone that does not answer is noticed");

is(["send", "pair", "ring", "browse", "folder", "accept"].map(x => run([x, "../x", "y", "z"])).every(r => r.status !== 0 && r.calls.length === 0), true, "a wrong id goes nowhere");
execFileSync("sh", ["-n", "utils/phone.sh"]);
console.log("ok phone");
