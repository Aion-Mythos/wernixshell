// Run: node tests/vpn.test.mjs
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
writeFileSync(p, readFileSync("utils/Vpn.js", "utf8").replace(/^\.pragma.*$/m, "") + "\nexport { parse, event, note, know, lost, lastUsed, find, why, callError, importResult, importError, keepsFiles, summary, listing }");
const V = await import(p);
const is = (got, want, m) => { if (JSON.stringify(got) !== JSON.stringify(want)) throw new Error(`FAIL ${m}: ${JSON.stringify(got)}, not ${JSON.stringify(want)}`); };
const ok = (c, m) => { if (!c) throw new Error("FAIL " + m); };

// ---------- the list: nmcli -t -f UUID,TYPE,STATE,TIMESTAMP,ACTIVE-PATH,NAME connection show ----------
const U = n => "00000000-0000-4000-8000-" + String(n).padStart(12, "0");
const A = n => "/org/freedesktop/NetworkManager/ActiveConnection/" + n;
const text = [
    `${U(1)}:802-11-wireless:activated:1700000000:${A(1)}:Home Wi-Fi`,
    `${U(2)}:vpn:activated:1700000500:${A(7)}:Work\\: \\\\office\\\\ "main" <b>x</b>`,
    `${U(3)}:wireguard::0::berlin`,
    `${U(4)}:vpn:activating:1600000000:${A(8)}:Two`, "lines", `${U(9)}\\:vpn\\:activated\\:1\\:\\:Fake`,
    `${U(5)}:vpn:deactivating:5:${A(9)}:Zed`, `${U(6)}:tun:activated:5:${A(4)}:tailscale0`, ""].join("\n");
const list = V.parse(text);
is(list.map(v => v.uuid), [U(3), U(4), U(2), U(5)], "only VPN connections, by name");
is(list[0], { uuid: U(3), wireguard: true, state: "off", used: 0, active: "", external: false, name: "berlin" }, "one that is off");
is(list[2], { uuid: U(2), wireguard: false, state: "on", used: 1700000500, active: A(7), external: false, name: 'Work: \\office\\ "main" <b>x</b>' }, "colons and backslashes in a name");
is([list[1].state, list[1].name], ["connecting", `Two lines ${U(9)}:vpn:activated:1::Fake`], "a name with line breaks cannot make up another connection");
is(list[3].state, "ending", "disconnecting");
is(V.parse(""), [], "nothing set up");
is(V.parse(`${U(1)}:vpn::0::a\\\n${U(2)}:vpn::0::b`).length, 2, "a backslash at the end of a name");
is(V.parse(`${U(1)}:vpn::0::\u202egnp\u0007`)[0].name, "gnp", "no control or direction marks");
is(V.parse(`${U(1)}:vpn::0::`)[0].name, "VPN without a name", "an empty name");

// What comes before the line "--" is `nmcli device status`: whether another program (wg-quick) made the connection.
const both = V.parse(`${U(2)}:connected\n${U(3)}:connected (externally)\n:unmanaged\n--\n${U(2)}:wireguard:activated:1:${A(2)}:a\n--\n${U(3)}:connected (externally)\n${U(3)}:wireguard:activated:1:${A(3)}:b\n`);
is(both.map(v => [v.uuid, v.external]), [[U(2), false], [U(3), true]], "made by another program"); ok(both[0].name.startsWith("a --"), "a name cannot bring in a second list");

// ---------- gdbus monitor ----------
is(V.event(`${A(7)}: org.freedesktop.NetworkManager.Connection.Active.StateChanged (uint32 4, uint32 10)`), { kind: "state", path: A(7), state: 4, reason: 10 }, "a state");
is(V.event("The name org.freedesktop.NetworkManager is owned by :1.5"), { kind: "back" }, "it is there");
is(V.event("The name org.freedesktop.NetworkManager does not have an owner"), { kind: "gone" }, "it went away");
for (const line of ["/org/freedesktop/NetworkManager/Settings: org.freedesktop.NetworkManager.Settings.NewConnection (objectpath '/org/freedesktop/NetworkManager/Settings/9',)",
    "/org/freedesktop/NetworkManager/Settings: org.freedesktop.NetworkManager.Settings.ConnectionRemoved (objectpath '/org/freedesktop/NetworkManager/Settings/9',)",
    "/org/freedesktop/NetworkManager/Settings/9: org.freedesktop.NetworkManager.Settings.Connection.Updated ()",
    "/org/freedesktop/NetworkManager: org.freedesktop.DBus.Properties.PropertiesChanged ('org.freedesktop.NetworkManager', {'ActiveConnections': <[objectpath '/org/freedesktop/NetworkManager/ActiveConnection/1']>}, @as [])"])
    is(V.event(line), { kind: "changed" }, "changed: " + line.slice(0, 90));
for (const line of ["/org/freedesktop/NetworkManager/AccessPoint/3: org.freedesktop.DBus.Properties.PropertiesChanged ('org.freedesktop.NetworkManager.AccessPoint', {'Strength': <byte 0x40>}, @as [])",
    "Monitoring signals from all objects owned by org.freedesktop.NetworkManager",
    `${A(7)}: org.freedesktop.DBus.Properties.PropertiesChanged ('x', {'Id': <'${A(7)}: org.freedesktop.NetworkManager.Connection.Active.StateChanged (uint32 4, uint32 10)'>}, @as [])`, ""])
    is(V.event(line), null, "not interesting: " + line.slice(0, 60));

// ---------- how a connection ended ----------
let w = {};
is(V.note(w, A(1), 1, 1), null, "connecting"); is(V.know(w, A(1), U(1), false), null, "now we know which");
is(V.note(w, A(1), 4, 10), { uuid: U(1), how: "failed", reason: 10 }, "a wrong password"); is(w, {}, "and it is forgotten");
V.know(w, A(2), U(2), true);
is(V.note(w, A(2), 4, 3), { uuid: U(2), how: "dropped", reason: 3 }, "it was on and the network went away");
V.know(w, A(3), U(3), false); V.note(w, A(3), 2, 1); V.note(w, A(3), 3, 2);
is(V.note(w, A(3), 4, 3), { uuid: U(3), how: "asked", reason: 3 }, "switched off by the person, in any program");
V.know(w, A(4), U(4), true);
is(V.note(w, A(4), 4, 11).how, "asked", "the connection was removed");
is(V.note(w, A(5), 4, 9), null, "it failed before we knew which one it is");
is(V.know(w, A(5), U(5), false), { uuid: U(5), how: "failed", reason: 9 }, "and then we do");
V.know(w, A(6), U(6), true); V.know(w, A(6), U(6), false);
is(V.note(w, A(6), 4, 0).how, "dropped", "an older list does not make it forget that it was on");
for (let i = 100; i < 300; i++) V.note(w, A(i), 4, 3);
ok(Object.keys(w).length <= 60, "Wi-Fi connections that ended do not pile up");
w = {}; V.know(w, A(1), U(1), true, true);
is(V.note(w, A(1), 4, 3).how, "asked", "another program made it, and takes it away"); V.know(w, A(1), U(1), true, true); is(V.lost(w), [], "nor is it lost with NetworkManager");
w = {}; V.know(w, A(1), U(1), true); V.know(w, A(2), U(2), false); V.note(w, A(3), 2, 1);
is(V.lost(w), [U(1)], "NetworkManager stopped: the ones that were on"); is(w, {}, "nothing is known any more");

// ---------- which one ----------
const v = (n, used, name, state = "off") => ({ uuid: U(n), wireguard: false, state, used, active: "", name });
is(V.lastUsed([v(1, 5, "a"), v(2, 9, "b"), v(3, 0, "c")]).uuid, U(2), "the last used one"); is(V.lastUsed([v(1, 0, "a"), v(2, 0, "b")]).uuid, U(1), "never used: the first"); is(V.lastUsed([]), null, "none");
is(V.find([v(1, 0, "a"), v(2, 0, "b"), v(3, 0, "b")], "a").uuid, U(1), "by name"); is(V.find([v(2, 0, "b"), v(3, 0, "b")], "b"), null, "two of that name: neither"); is(V.find([v(2, 0, "b"), v(3, 0, "b")], U(3)).uuid, U(3), "by UUID"); is(V.find([v(1, 0, "a")], ""), null, "nothing given");

// ---------- words ----------
ok(/password/i.test(V.why(10, "failed", false)), "wrong password"); ok(/save/i.test(V.why(9, "failed", false)), "no password"); ok(/reply/.test(V.why(6, "failed", false)), "no reply");
for (const how of ["failed", "dropped"]) for (const wg of [true, false]) for (let r = 0; r < 20; r++) ok(/^[A-Z].*\.$/.test(V.why(r, how, wg)), `a sentence for ${how} ${r}`);
ok(/openvpn.*not installed/i.test(V.callError("Call failed: The VPN service 'org.freedesktop.NetworkManager.openvpn' was not installed.\n")), "plugin missing");
ok(/no network/i.test(V.callError("Call failed: Could not find source connection.")), "offline"); ok(/allowed/.test(V.callError("Call failed: Not authorized to control networking.")), "not allowed");
is(V.callError("Call failed: Something else\n"), "NetworkManager says: Something else", "anything else"); ok(V.callError("").length > 10, "nothing said");

is(V.summary([]), "", "no VPN");
is(V.summary([v(1, 0, "Home")]), "Home is off", "one, off"); is(V.summary([v(1, 1, "Home"), v(2, 2, "Work")]), "Off, last used: Work", "several, off"); is(V.summary([v(1, 0, "Home"), v(2, 0, "Work")]), "Off", "several, never used");
is(V.summary([v(1, 0, "Home", "on"), v(2, 2, "Work")]), "Connected to Home", "one on"); is(V.summary([v(1, 0, "Home", "on"), v(2, 2, "Work", "on")]), "Connected to Home and Work", "two on");
is(V.summary([v(1, 0, "Home", "on"), v(2, 2, "Work", "connecting")]), "Connecting to Work…", "connecting goes first"); is(V.summary([v(1, 0, "Home", "ending")]), "Disconnecting…", "ending");
is(V.summary([v(1, 0, "Home")], { [U(1)]: "No reply." }), "No reply. (Home)", "what went wrong"); is(V.summary([v(1, 0, "Home"), v(2, 0, "Work")], { [U(2)]: "Lost.", [U(1)]: "No reply.", [U(9)]: "Gone." }), "No reply. (Home)", "the latest, of those that are still there"); is(V.summary([v(1, 0, "Home"), v(2, 0, "Work", "on")], { [U(1)]: "No reply." }), "Connected to Work", "not while another one is on");
is(V.listing([v(1, 0, "Home", "on"), v(2, 0, "Work")]), `on\t${U(1)}\tHome\noff\t${U(2)}\tWork`, "for scripts");

// ---------- import ----------
is(V.importResult(`uuid ${U(1)}\ncommands PostUp PostDown\n`), { uuid: U(1), commands: ["PostUp", "PostDown"], stays: false, taken: false }, "added"); is(V.importResult("commands \n"), { uuid: "", commands: [], stays: false, taken: false }, "not added");
is(V.importResult(`uuid ${U(1)}\nstays\n`), { uuid: U(1), commands: [], stays: true, taken: false }, "it cannot be switched off"); is(V.importResult("taken\n").taken, true, "the name is taken");
ok(/Rename/.test(V.importError("", true)) && /\.cert\/nm-openvpn/.test(V.importError("", true)), "what to do then, and where the files are");
ok(V.keepsFiles("vpn.data:ca = /home/a/.cert/nm-openvpn/client-ca.pem, remote = x\n"), "key files of its own"); ok(!V.keepsFiles("vpn.data:ca = /home/a/keys/ca.pem, remote = x\n"), "the person's own files");
const wg = "Error: failed to import '/home/a/my long name.conf': ";
ok(/15/.test(V.importError(wg + 'The name of the WireGuard config must be a valid interface name followed by ".conf".')), "the file name");
is(V.importError(wg + "invalid value for 'Address' at /home/a/x.conf:12."), "Line 12 of the file is not right (Address).", "a line"); is(V.importError(wg + "invalid secret 'PrivateKey' at /home/a/x.conf:2."), "Line 2 of the file is not right (PrivateKey).", "a key");
is(V.importError(wg + "unrecognized line at /home/a/x.conf:3."), "Line 3 of the file is not right.", "an unknown line"); is(V.importError("Error: failed to import '/a.ovpn': configuration error: unsupported comp-lzo argument (line 8)."), "Line 8 of the file is not right.", "OpenVPN's way");
ok(/networkmanager-openvpn/.test(V.importError("Error: failed to find VPN plugin for openvpn.")), "plugin missing"); ok(/networkmanager-openvpn/.test(V.importError("Error: failed to load VPN plugin: missing plugin file \"x\".")), "plugin without its editor part");
ok(!/secretthing/.test(V.importError("Error: secretthing")), "what we do not know is not repeated"); ok(/allowed/.test(V.importError("Error: Failed to add 'x' connection: Insufficient privileges")), "not allowed");
console.log("vpn: ok");
