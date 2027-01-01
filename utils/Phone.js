// The phone link through KDE Connect: reads what utils/phone.sh prints and what the daemon signals, for services/Phone.qml.
// Names, keys, numbers and paths come from other devices, some of them not paired: every value is checked and bounded here.
.pragma library

var PATH = "/modules/kdeconnect";
var IFACE = "org.kde.kdeconnect";
var TYPES = ["phone", "tablet", "laptop", "desktop", "tv"];
var MOST = 30;                     // devices; anybody on the network can announce some

// One line of text without control or direction characters and without < and >, so that no Label takes it for mark-up.
function clean(text, most) {
    if (typeof text !== "string") return "";
    var plain = text.slice(0, 2000).replace(/[\t\n\r]+/g, " ").replace(/[\u0000-\u001f\u007f-\u009f\u061c\u200b-\u200f\u2028-\u202e\u2060-\u206f\ufeff\ufff9-\ufffb<>]/g, "").trim();
    return Array.from(plain).slice(0, most).join("");
}
function percent(n) { return Number.isInteger(n) && n >= 0 && n <= 100 ? n : -1; }
function bars(n) { return Number.isInteger(n) && n >= 0 && n <= 4 ? n : -1; }
function isId(id) { return typeof id === "string" && /^[A-Za-z0-9_]{1,64}$/.test(id); }
// "1A2B 3C4D". While nobody is pairing the daemon gives a sentence instead, so only a real key is shown.
function key(text) { return typeof text === "string" && /^[0-9a-f]{8}$/i.test(text) ? text.slice(0, 4).toUpperCase() + " " + text.slice(4).toUpperCase() : ""; }

function nothing() { return { installed: false, running: false, whole: false, name: "", devices: [] }; }

function data(json) { try { var d = JSON.parse(json).data; return Array.isArray(d) ? d[0] : undefined; } catch (e) { return undefined; } }
function prop(all, name, type) { var v = all ? all[name] : undefined; return v && typeof v.data === type ? v.data : undefined; }

// Lines of "<what> <id or -> <busctl's JSON>". whole: every device answered. One that did not stays as it was in `before`.
function read(text, before) {
    var out = nothing(), found = new Map(), expected = [], end = false;
    String(text).split("\n").forEach(line => {
        var m = line.match(/^([a-z]+) (\S+) (.+)$/);
        if (!m) return;
        var what = m[1], id = m[2];
        if (what === "installed") { out.installed = true; return; }
        if (what === "running") { out.running = true; return; }
        if (what === "end") { end = true; return; }
        if (what === "expect") { if (isId(id) && expected.length < MOST) expected.push(id); return; }
        var d = data(m[3]);
        if (what === "name") { out.name = clean(d, 40); return; }
        if (!isId(id) || d === undefined || d === null) return;
        if (what === "device" && typeof d === "object" && !Array.isArray(d)) { if (found.has(id) || found.size < MOST) found.set(id, device(id, d)); return; }
        var dev = found.get(id);
        if (!dev || !dev.reachable) return;
        if (what === "plugins" && Array.isArray(d))
            dev.can = { ring: d.includes("kdeconnect_findmyphone"), send: d.includes("kdeconnect_share"), clipboard: d.includes("kdeconnect_clipboard"), browse: d.includes("kdeconnect_sftp") };
        else if (what === "battery") { dev.charge = percent(prop(d, "charge", "number")); dev.charging = prop(d, "isCharging", "boolean") === true; }
        else if (what === "signal") { dev.strength = bars(prop(d, "cellularNetworkStrength", "number")); dev.network = clean(prop(d, "cellularNetworkType", "string"), 12); }
    });
    var missing = expected.filter(id => !found.has(id));
    out.whole = end && missing.length === 0;
    out.devices = Array.from(found.values()).concat(before ? before.devices.filter(d => missing.includes(d.id)) : []);
    return out;
}
function device(id, all) {
    var state = prop(all, "pairState", "number"), type = prop(all, "type", "string");
    var pairing = state === 1 ? "waiting" : state === 2 ? "asked" : "";
    return { id: id, name: clean(prop(all, "name", "string"), 40) || "Unnamed device", type: TYPES.includes(type) ? type : "unknown",
             reachable: prop(all, "isReachable", "boolean") === true, paired: prop(all, "isPaired", "boolean") === true,
             pairing: pairing, key: pairing ? key(prop(all, "verificationKey", "string")) : "",
             can: { ring: false, send: false, clipboard: false, browse: false }, charge: -1, charging: false, strength: -1, network: "" };
}

// One line of `busctl monitor`: { state, again: read everything again, failed: { id, why } or null, gone: the daemon left }.
function heard(state, line) {
    var out = { state: state, again: false, failed: null, gone: false }, m;
    try { m = JSON.parse(line); } catch (e) { return out; }
    var said = m && m.payload ? m.payload.data : null;
    if (!Array.isArray(said) || typeof m.path !== "string") return out;
    if (m.member === "NameOwnerChanged") {
        if (m.sender !== "org.freedesktop.DBus" || said[0] !== IFACE) return out;
        out.gone = said[2] === ""; out.again = !out.gone;
        if (out.gone) out.state = Object.assign({}, state, { running: false, devices: [] });
        return out;
    }
    if (m.interface === IFACE + ".daemon") { out.again = m.path === PATH; return out; }
    var at = m.path.match(/^\/modules\/kdeconnect\/devices\/([A-Za-z0-9_]{1,64})(?:\/([a-z_]+))?$/);
    if (!at) return out;
    if (m.interface === IFACE + ".device") {
        if (m.member === "pairingFailed") out.failed = { id: at[1], why: clean(said[0], 120) };
        out.again = true;
        return out;
    }
    if (m.member !== "refreshed" || (at[2] !== "battery" && at[2] !== "connectivity_report")) return out;
    var old = state.devices.find(d => d.id === at[1]);
    if (!old) { out.again = true; return out; }
    var now = at[2] === "battery" ? { charging: said[0] === true, charge: percent(said[1]) } : { network: clean(said[0], 12), strength: bars(said[1]) };
    if (Object.keys(now).every(k => now[k] === old[k])) return out;
    out.state = Object.assign({}, state, { devices: state.devices.map(d => d === old ? Object.assign({}, d, now) : d) });
    return out;
}

// The paired phones and tablets, those in reach first. (KDE Connect also links computers; Settings lists those.)
function isPhone(d) { return d.type !== "laptop" && d.type !== "desktop" && d.type !== "tv"; }
function phones(state) {
    return state.devices.filter(d => d.paired && isPhone(d)).sort((a, b) => b.reachable - a.reachable || a.name.localeCompare(b.name) || (a.id < b.id ? -1 : 1));
}
// Without a choice the first one. `held`: no other may take the place of the one that is shown.
function chosen(list, id, held) { return list.find(d => d.id === id) || (held && id !== "" ? null : list[0]) || null; }
// The phone that stays chosen when the list changes: the same one, or else the only one or the first in reach.
function keep(id, list) { return list.some(d => d.id === id) ? id : list.length === 1 || list[0]?.reachable ? list[0].id : ""; }

// The new list of "why pairing did not work". One that you refused or cancelled here (`refused`: id -> when) is no failure.
function pairFailed(failures, refused, failed, now) {
    var out = Object.assign({}, failures);
    if (now - (refused[failed.id] ?? -1e9) < 10000) delete out[failed.id]; else out[failed.id] = failed.why || "It did not work";
    return out;
}
// Something to do while `doing` is not done: does it wait in the queue? The same thing twice (a double click) does not, files do.
function later(queue, doing, next) {
    return next.what === "send" || ![doing].concat(queue).some(j => j.what === next.what && j.args.join("\n") === next.args.join("\n"));
}
function icon(type) { return { laptop: "laptop", desktop: "computer", tv: "tv", phone: "smartphone", tablet: "smartphone" }[type] || "devices"; }
function status(d) {
    if (!d.reachable) return "Out of reach";
    var parts = [];
    if (d.charge >= 0) parts.push(d.charge + "%" + (d.charging ? ", charging" : ""));
    if (d.strength >= 0) parts.push((d.network !== "" ? d.network + ", signal " : "Signal ") + d.strength + " of 4");
    return parts.join(" · ") || "In reach";
}

// Is a phone paired? From the daemon's own list (~/.config/kdeconnect/trusted_devices), so it need not run for this.
function trusted(text) {
    return String(text || "").slice(0, 1e6).split(/^\[/m).slice(1).some(part => {
        var type = part.match(/^type=(.*)$/m);
        return /^name=/m.test(part) && (!type || isPhone({ type: type[1].trim() }));
    });
}

// A path as an address and back, "" for what is not a full path here.
function fileUrl(path) {
    if (typeof path !== "string" || path[0] !== "/") return "";
    try { return "file://" + path.split("/").map(encodeURIComponent).join("/"); } catch (e) { return ""; }
}
function pathOf(text) {
    if (typeof text !== "string") return "";
    if (text[0] === "/") return text;
    if (text.indexOf("file:///") !== 0) return "";
    try { return decodeURIComponent(text.slice(7)); } catch (e) { return ""; }
}

// Where received files go: `config` is the device's kdeconnect_share/config, "%1" in it stands for the device's name.
function folder(config, home, downloads, name) {
    var usual = downloads[0] === "/" ? downloads : home + "/Downloads";
    var m = String(config).match(/^incoming_path=(.*)$/m);
    if (!m) return usual;
    var path = m[1].trim();
    if (/^".*"$/.test(path)) path = path.slice(1, -1);
    path = path.replace(/\\x([0-9a-f]{1,4})/gi, (all, hex) => String.fromCharCode(parseInt(hex, 16))).replace(/\\(["\\])/g, "$1").replace(/^~(?=\/|$)/, home).replace(/%1/g, name);
    return path[0] === "/" && !path.split("/").includes("..") ? path : usual;
}

// Should the low battery toast show now? `warned` remembers the last one per phone.
function warning(warned, d) {
    if (!d.reachable || d.charge < 0) return false;
    if (d.charging || d.charge > 20) { delete warned[d.id]; return false; }
    if (d.charge > 15) return false;
    var level = d.charge <= 5 ? 5 : 15;
    if (level >= (warned[d.id] || 100)) return false;
    warned[d.id] = level;
    return true;
}

// What utils/phone.sh or busctl says when something did not work, in a line for people.
function failure(text) {
    var last = clean(String(text).trim().split("\n").pop(), 160);
    if (last === "") return "KDE Connect did not answer.";
    return /unknown object|no such (object|interface|method)|UnknownObject|not reachable/i.test(last) ? "The phone is out of reach." : last;
}
