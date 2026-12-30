// Run: node tests/standalone.test.mjs
// The shell stands alone on Arch Linux: no discontinued-distro names, and the OS is whatever /etc/os-release says.
import { readFileSync, writeFileSync, readdirSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { execFileSync } from "node:child_process";
import assert from "node:assert/strict";

const root = new URL("..", import.meta.url).pathname;
const read = f => readFileSync(root + f, "utf8");

// ---------- the old names ----------
const skip = new Set([".git", "target", "dist", "node_modules", ".superpowers"]);
// Historical design documents, and this file.
const history = f => f.startsWith("docs/superpowers/") || f === "tests/standalone.test.mjs";
const text = /(\.(qml|js|mjs|rs|py|sh|md|txt|json|toml|css|html|svg|conf|desktop|service|policy|install|plymouth|script|blood|ya?ml|path)|PKGBUILD|wernix-doctor|VERSION)$/;
const walk = d => readdirSync(root + d, { withFileTypes: true }).flatMap(e =>
    skip.has(e.name) ? [] : e.isDirectory() ? walk(d + e.name + "/") : e.isFile() && text.test(e.name) ? [d + e.name] : []);
const old = /wernix[ _-]?os|vexilion|vaxison|dots[ _-]?os|ortiplex/i;
const left = [];
for (const f of walk("").filter(f => !history(f))) {
    read(f).split("\n").forEach((line, i) => {
        let l = line.replace(/\bwernixos\b(?!\.)/g, "");          // the default theme's id, saved in users' settings
        if (/^\s*(replaces|conflicts)=/.test(l) || f === "wrx/src/snap.rs") l = l.replace(/ortiplex/gi, "");   // upgrades and old snapshots
        if (old.test(l)) left.push(`${f}:${i + 1}: ${line.trim().slice(0, 90)}`);
    });
}
assert.deepEqual(left, [], "old names are gone");

// ---------- /etc/os-release ----------
const d = mkdtempSync(tmpdir() + "/w-");
writeFileSync(d + "/m.mjs", read("utils/OsRelease.js").replace(/^\.pragma.*$/m, "") + "\nexport {parse}");
const { parse } = await import(d + "/m.mjs");
assert.deepEqual(parse('NAME="Arch Linux"\nPRETTY_NAME="Arch"\nLOGO=archlinux-logo\n'), { name: "Arch Linux", logo: "archlinux-logo" });
assert.deepEqual(parse("# comment\nNAME='Endeavour'\n"), { name: "Endeavour", logo: "" });
assert.deepEqual(parse(""), { name: "Linux", logo: "" });

// The login screen's copy of it: read by a script running as root, so only plain characters get through.
const fn = /^os_field\(\) \{.*?^\}/ms.exec(read("packaging/sync-sddm.sh"));
assert.ok(fn, "sync-sddm.sh reads os-release");
const field = (content, key) => {
    writeFileSync(d + "/os-release", content);
    return execFileSync("bash", ["-euo", "pipefail", "-c", `${fn[0]}\nos_field ${key}`], { env: { ...process.env, OS_RELEASE: d + "/os-release" } }).toString().trim();
};
assert.equal(field('NAME="Arch Linux"\nLOGO=archlinux-logo\n', "NAME"), "Arch Linux");
assert.equal(field('NAME="Arch Linux"\nLOGO=archlinux-logo\n', "LOGO"), "archlinux-logo");
assert.equal(field('NAME="a/b&c\\\\d\ne=1"\n', "NAME"), "abcde1");
assert.equal(field("ID=x\n", "LOGO"), "");

// The boot splash writes the name as text; the installer fills it in.
assert.match(read("packaging/plymouth/wernix/wernix.script"), /Image\.Text\("@OSNAME@"/);
assert.match(read("packaging/install-boot-themes.sh"), /@OSNAME@/);
console.log("ok: standalone");
