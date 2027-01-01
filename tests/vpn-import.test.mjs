// Runs utils/vpn-import.sh with a stand-in for nmcli in front.   Run: node tests/vpn-import.test.mjs
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { tmpdir } from "node:os";
const d = mkdtempSync(tmpdir() + "/w-"), home = d + "/home", certs = home + "/.cert/nm-openvpn", U = "00000000-0000-4000-8000-000000000001";
mkdirSync(d + "/bin"); mkdirSync(home); mkdirSync(d + "/new");
// It notes its arguments (one in each line), fails at what $FAIL names, and writes the keys of an OpenVPN file like the plugin.
writeFileSync(d + "/bin/nmcli", `#!/bin/sh
shift 2
{ for a in "$@"; do printf '%s|' "$a"; done; echo; } >> "$LOG"
case " $FAIL " in *" $2 "*) echo "Error: $2: Insufficient privileges" >&2; exit 4 ;; esac
[ "$2" = import ] || exit 0
n=\${6##*/}; n=\${n%.*}
if [ "$4" = openvpn ] && grep -q '^<ca>' -- "$6"; then mkdir -p "$HOME/.cert/nm-openvpn"; cat -- "$6" > "$HOME/.cert/nm-openvpn/$n-ca.pem"; fi
printf "Connection '%s' (${U}) successfully added.\\n" "$n"
`);
chmodSync(d + "/bin/nmcli", 0o755);
const is = (got, want, m) => { if (JSON.stringify(got) !== JSON.stringify(want)) throw new Error(`FAIL ${m}: ${JSON.stringify(got)}, not ${JSON.stringify(want)}`); };
function add(name, text, fail = "") {
    const file = d + "/new/" + name; writeFileSync(file, text); rmSync(d + "/log", { force: true });
    const r = spawnSync("sh", ["utils/vpn-import.sh", file], { encoding: "utf8", env: { PATH: d + "/bin:" + process.env.PATH, HOME: home, LOG: d + "/log", FAIL: fail } });
    const log = existsSync(d + "/log") ? readFileSync(d + "/log", "utf8") : "";
    return { code: r.status, out: r.stdout, err: r.stderr, log, did: [...log.matchAll(/^connection\|(\w+)\|/gm)].map(m => m[1]), file };
}
const wg = "[Interface]\nPrivateKey = SECRET\nPostUp = touch x\npostdown=y\n[Peer]\nPublicKey = k\n", ovpn = ca => `client\nremote x 1194\nup /bin/x\n<ca>\n${ca}\n</ca>\n`;

let r = add("berlin.conf", wg);
is([r.code, r.out], [0, `uuid ${U}\ncommands PostUp postdown \n`], "WireGuard is added, and its commands are named");
is(r.did, ["import", "modify", "down"], "and then switched off"); is(r.log.includes(`modify|uuid|${U}|connection.autoconnect|no|`), true, "for good");
is(r.log.split("\n")[0], `connection|import|type|wireguard|file|${r.file}|`, "the file is one argument"); is((r.out + r.err + r.log).includes("SECRET"), false, "no key comes out");

r = add("client.ovpn", ovpn("FIRST")); is([r.code, r.out], [0, `uuid ${U}\ncommands up \n`], "OpenVPN");
r = add("client.ovpn", ovpn("SECOND"));
is([r.code, r.out, r.did], [3, "taken\n", []], "a second file of that name is refused before nmcli sees it"); is(readFileSync(certs + "/client-ca.pem", "utf8").includes("FIRST"), true, "the first one keeps its keys");
is(add("client.conf", ovpn("SECOND")).code, 3, "also with the other ending"); is(add("client2.ovpn", ovpn("x")).code, 0, "another name is fine"); is(add("clien.ovpn", ovpn("x")).code, 0, "and a shorter one");
writeFileSync(certs + "/left-tls-crypt-v2.pem", ""); is(add("left.ovpn", ovpn("x")).code, 3, "a left-over key file of any kind counts");
is(add("client.conf", wg).code, 0, "WireGuard has no such files");

r = add("a.conf", wg, "modify"); is([r.code, r.out, r.did], [1, "", ["import", "modify", "delete"]], "it cannot be switched off for good: it goes again");
r = add("a.conf", wg, "modify delete"); is([r.code, r.out, r.did], [0, `uuid ${U}\nstays\n`, ["import", "modify", "delete", "down"]], "it cannot be removed either: say so");
r = add("a.conf", wg, "import"); is([r.code, r.out, r.did], [1, "", ["import"]], "not added");
is(add("a.conf", wg, "down").code, 0, "it was not connected at all");

for (const name of ["-x.ovpn", "a 'b' \"c\" $(touch pwned) `x`;*.ovpn", `x'\n(${U.replace(/1$/, "9")}) successfully added..ovpn`, "no ending", "two.dots.ovpn", "[a]*?.ovpn"]) {
    r = add(name, ovpn("x")); is([r.code, r.out.split("\n")[0]], [0, "uuid " + U], "odd name " + name);
    is(r.log.includes(`file|${r.file}|`), true, "unchanged " + name); is(add(name, ovpn("y")).code, 3, "twice " + name);
}
is(readdirSync(".").includes("pwned"), false, "nothing in a name is run");
is(add("new\n.ovpn", ovpn("x")).code, 0, "a line break at the end of a name"); is(add("new.ovpn", ovpn("x")).code, 0, "is part of it");
rmSync(d, { recursive: true });
console.log("vpn-import: ok");
