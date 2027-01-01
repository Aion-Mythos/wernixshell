.pragma library
// VPN connections as NetworkManager knows them: reading nmcli's terse list and gdbus' signals, and saying in plain words why
// a connection ended. The names come from files made by others, so they are only ever text.

const fields = "UUID,TYPE,STATE,TIMESTAMP,ACTIVE-PATH,NAME";     // what nmcli is asked for; the name comes last

// nmcli puts a backslash before every ":" and "\" in a value.
function split(line) {
    const out = [""];
    for (let i = 0; i < line.length; i++) {
        if (line[i] === "\\" && i + 1 < line.length) out[out.length - 1] += line[++i];
        else if (line[i] === ":") out.push("");
        else out[out.length - 1] += line[i];
    }
    return out;
}
// One line without control characters and marks that turn the reading direction.
function tidy(name) {
    return name.replace(/[\s\u2028\u2029]+/g, " ").replace(/[\u0000-\u001f\u007f-\u009f\u200e\u200f\u202a-\u202e\u2066-\u2069]/g, "").trim() || "VPN without a name";
}
// -> [{ uuid, wireguard, state: "off" | "connecting" | "on" | "ending", used (seconds), active (D-Bus path), external, name }], by name.
// A line that does not start with a UUID and a bare ":" is the rest of a name with a line break in it. Above the first line
// "--" are the connections of the devices, without names: it says there which ones another program made, like wg-quick.
function parse(text) {
    const rows = [], cut = /^--$/m.exec(text)?.index ?? -1;
    const external = new Set(cut < 0 ? [] : text.slice(0, cut).split("\n").filter(l => l.includes("(externally)")).map(l => l.slice(0, 36)));
    if (cut >= 0) text = text.slice(cut + 3);
    for (const line of text.split("\n")) {
        if (/^[0-9a-f-]{36}:/.test(line)) rows.push(line);
        else if (rows.length) rows[rows.length - 1] += "\n" + line;
    }
    const states = { activating: "connecting", activated: "on", deactivating: "ending" };
    return rows.map(split).filter(f => f[1] === "vpn" || f[1] === "wireguard")
        .map(f => ({ uuid: f[0], wireguard: f[1] === "wireguard", state: states[f[2]] ?? "off", used: Number(f[3]) || 0,
                     active: (f[4] ?? "").startsWith("/") ? f[4] : "", external: external.has(f[0]), name: tidy(f.slice(5).join(":")) }))
        .sort((a, b) => a.name.localeCompare(b.name) || (a.uuid < b.uuid ? -1 : 1));
}

// A line of `gdbus monitor`: a connection that changed its state, something else that changes the list, or NetworkManager
// itself coming and going; null for the rest (signal strengths...).
function event(line) {
    const m = /^(\/org\/freedesktop\/NetworkManager\/ActiveConnection\/\d+): org\.freedesktop\.NetworkManager\.Connection\.Active\.StateChanged \((?:uint32 )?(\d+), (?:uint32 )?(\d+)\)/.exec(line);
    if (m) return { kind: "state", path: m[1], state: Number(m[2]), reason: Number(m[3]) };
    if (/^The name org\.freedesktop\.NetworkManager is owned/.test(line)) return { kind: "back" };
    if (/^The name org\.freedesktop\.NetworkManager does not/.test(line)) return { kind: "gone" };
    if (/^\/org\/freedesktop\/NetworkManager\/Settings(\/\d+)?: org\.freedesktop\.NetworkManager\.Settings\.(NewConnection|ConnectionRemoved|Connection\.Updated) /.test(line)
        || /^\/org\/freedesktop\/NetworkManager: org\.freedesktop\.DBus\.Properties\.PropertiesChanged .*'ActiveConnections': /.test(line)) return { kind: "changed" };
    return null;
}

// ---------- how a connection ended ----------
// `watch` is { active path: { uuid, on, user, over, reason } }. The signals name only the path; which connection that is comes
// from the list or from the call that started it, before or after the signal. As soon as both are known and it is over, the
// answer is { uuid, how, reason }: "asked" (switched off by the person, or removed), "dropped" (it was on) or "failed".
const ACTIVATED = 2, DEACTIVATED = 4, BY_USER = 2, REMOVED = 11;       // NMActiveConnectionState and ...StateReason
function settle(watch, path) {
    const p = watch[path];
    if (!p.uuid || !p.over) return null;
    delete watch[path];
    return { uuid: p.uuid, how: p.user ? "asked" : p.on ? "dropped" : "failed", reason: p.reason };
}
function entry(watch, path) {
    if (!watch[path]) {
        watch[path] = {};
        const paths = Object.keys(watch);                             // Wi-Fi and cables are in here too: do not keep them for ever
        if (paths.length > 50) for (const old of paths.slice(0, 25)) if (!watch[old].uuid) delete watch[old];
    }
    return watch[path];
}
function note(watch, path, state, reason) {
    const p = entry(watch, path);
    if (state === ACTIVATED) p.on = true;
    if (reason === BY_USER && state > ACTIVATED || reason === REMOVED) p.user = true;
    if (state === DEACTIVATED) { p.over = true; p.reason = reason; }
    return settle(watch, path);
}
// What another program made (`external`) is that program's business: its end is never a surprise.
function know(watch, path, uuid, on, external) {
    const p = entry(watch, path);
    p.uuid = uuid; p.user = p.user || external; p.on = p.on || on;
    return settle(watch, path);
}
// NetworkManager itself stopped: the connections that were on until now. Everything is forgotten.
function lost(watch) {
    const were = Object.keys(watch).map(k => watch[k]).filter(p => p.uuid && p.on && !p.user).map(p => p.uuid);
    for (const path in watch) delete watch[path];
    return were;
}

// ---------- which one ----------
function lastUsed(list) { return list.reduce((best, v) => best === null || v.used > best.used ? v : best, null); }
// By UUID, or by a name that only one has.
function find(list, which) {
    const named = list.filter(v => v.name === which);
    return list.find(v => v.uuid === which) ?? (named.length === 1 ? named[0] : null);
}

// ---------- words ----------
function why(reason, how, wireguard) {
    if (how === "dropped") switch (reason) {
        case 3: case 12: case 14: return wireguard ? "Its connection was lost or closed." : "The network connection was lost.";
        case 4: return "The VPN program stopped.";
        case 6: return "The server stopped replying.";
        case 10: return "The server refused the login.";
        default: return "NetworkManager gave no reason.";
    }
    switch (reason) {
        case 3: return wireguard ? "It could not be set up. Check its key and addresses." : "The network connection was lost.";
        case 4: return "The VPN program stopped before it was connected.";
        case 5: return "The network settings from the server do not work here.";
        case 6: return "The server did not reply.";
        case 7: case 8: return "The VPN program did not start.";
        case 9: return "It needs a password that is not saved. Save it in the connection.";
        case 10: return "Wrong user name or password.";
        case 12: return "The network connection it needs is not there.";
        case 13: case 14: return "Its network device could not be made.";
        default: return "NetworkManager gave no reason.";
    }
}
const denied = /not authorized|insufficient privileges|access denied|not permitted|authentication is required/i;
// What a refused call to NetworkManager means.
function callError(text) {
    const plugin = /The VPN service '([^']*)' was not installed/.exec(text);
    if (plugin) return "The plugin for this kind of VPN (" + tidy(plugin[1].split(".").pop()).slice(0, 40) + ") is not installed.";
    if (/source connection|base (device|connection) for/i.test(text)) return "There is no network connection.";
    if (denied.test(text)) return "You are not allowed to change network connections.";
    const last = text.trim().split("\n").pop().replace(/^(Call failed|Error): */, "");
    return last === "" ? "NetworkManager does not answer." : "NetworkManager says: " + tidy(last).slice(0, 160);
}
// The line under "VPN" in quick settings. `errors` is { uuid: what went wrong }.
function summary(list, errors) {
    const of = state => list.filter(v => v.state === state).map(v => v.name);
    const on = of("on"), connecting = of("connecting");
    if (list.length === 0) return "";
    if (connecting.length) return "Connecting to " + connecting[0] + "…";
    if (of("ending").length) return "Disconnecting…";
    if (on.length) return "Connected to " + on.join(" and ");
    const wrong = Object.keys(errors ?? {}).map(uuid => list.find(v => v.uuid === uuid)).filter(v => v).pop();      // the latest
    if (wrong) return errors[wrong.uuid] + " (" + wrong.name + ")";        // the name last: a long one must not hide the reason
    if (list.length === 1) return list[0].name + " is off";
    const last = lastUsed(list);
    return last.used > 0 ? "Off, last used: " + last.name : "Off";
}
// For scripts: a state, a UUID and a name on each line, with tabs between them.
function listing(list) { return list.map(v => [v.state, v.uuid, v.name].join("\t")).join("\n"); }

// ---------- adding one from a file ----------
// The answer of utils/vpn-import.sh. stays: it is there, but could not be switched off for good; taken: refused, for its name.
function importResult(text) {
    return { uuid: /^uuid ([0-9a-f-]{36})$/m.exec(text)?.[1] ?? "", commands: (/^commands (.*)$/m.exec(text)?.[1] ?? "").split(" ").filter(c => c !== ""),
             stays: /^stays$/m.test(text), taken: /^taken$/m.test(text) };
}
// Only messages we know are shown, never the text itself: it could quote from a file with keys in it.
function importError(text, taken) {
    if (taken) return "A VPN from a file with this name was added before, or its key files are still in ~/.cert/nm-openvpn. Rename the file first.";
    if (/valid interface name/.test(text)) return "WireGuard uses the file's name for its network device. Rename the file to at most 15 letters, digits, - or _, with .conf at the end.";
    if (/VPN plugin/.test(text)) return "The plugin for OpenVPN is not installed. On Arch it is in the package networkmanager-openvpn.";
    if (denied.test(text)) return "You are not allowed to add network connections.";
    if (/not running/.test(text)) return "NetworkManager is not running.";
    const line = /(?::|\(line )(\d+)\)?\.?\s*$/.exec(text.trim())?.[1], key = /invalid (?:value for|secret) '([A-Za-z]+)'/.exec(text)?.[1];
    if (line) return "Line " + line + " of the file is not right" + (key ? " (" + key + ")" : "") + ".";
    return "This is not a WireGuard or OpenVPN file that NetworkManager can read.";
}
// The OpenVPN plugin writes the keys of an added file into a folder of its own, and leaves them there when the connection goes.
// `text` is the connection's vpn.data, which has paths and no secrets.
function keepsFiles(text) { return text.includes("/.cert/nm-openvpn/"); }
