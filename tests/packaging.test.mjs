// What the package tells the person who installs it.
import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { chmodSync, existsSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { fileURLToPath } from "node:url";

const hooks = fileURLToPath(new URL("../packaging/wernixshell.install", import.meta.url));
const said = execFileSync("bash", ["-c", 'source "$1"; post_install', "bash", hooks], { encoding: "utf8" });

// pbd refuses to start while the daemon it replaced is still running, though its package is gone.
const stop = said.indexOf("systemctl stop power-profiles-daemon.service");
assert.ok(stop >= 0, "says to stop the old daemon");
assert.ok(stop < said.indexOf("systemctl enable --now pbd.service"), "before enabling pbd");
// The two AUR packages the system monitor needs: build-package.sh asks yay for them (yay itself asks you).
if (process.arch === "x64") {
    const bin = mkdtempSync(tmpdir() + "/pkg-");
    const stub = (name, body) => { writeFileSync(`${bin}/${name}`, `#!/bin/sh\n${body}\n`); chmodSync(`${bin}/${name}`, 0o755); };
    stub("pacman", `[ -e ${bin}/installed ]`);
    stub("yay", `echo "$*" > ${bin}/yay.log; : > ${bin}/installed`);
    stub("git", "exit 7");          // stop right after the check: nothing is built here
    const script = fileURLToPath(new URL("../packaging/build-package.sh", import.meta.url));
    const run = spawnSync("bash", [script], { env: { ...process.env, PATH: `${bin}:${process.env.PATH}` }, encoding: "utf8" });
    assert.ok(existsSync(`${bin}/yay.log`), "asks yay: " + run.stderr);
    assert.equal(readFileSync(`${bin}/yay.log`, "utf8").trim(), "-S --needed blood-lang wgpu-native");
    assert.equal(run.status, 7, "goes on to build");
    rmSync(bin, { recursive: true });
}
assert.match(readFileSync(new URL("../packaging/build-package.sh", import.meta.url), "utf8"), /makepkg -sf /, "installs missing dependencies");

// Every see-through window of the shell is blurred, the Beginner Friendly flyouts too.
const rule = readFileSync(new URL("../services/SystemTheme.qml", import.meta.url), "utf8").match(/wernixshell-\(([a-z|]+)\)/)[1].split("|");
assert.ok(rule.includes("flyout"), "blur behind flyouts");

// CI runs every test there is.
const ci = readFileSync(new URL("../.github/workflows/ci.yml", import.meta.url), "utf8");
for (const t of readdirSync(new URL(".", import.meta.url)).filter(n => n.endsWith(".test.mjs") && !n.startsWith("fonts") && !n.startsWith("qml-types")))
    assert.ok(ci.includes("tests/" + t), "CI runs " + t);
assert.match(ci, /crate: \[[^\]]*\bwrx\b/, "CI tests wrx");
console.log("ok: packaging");
