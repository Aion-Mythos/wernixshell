// What the package tells the person who installs it.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const hooks = fileURLToPath(new URL("../packaging/wernixshell.install", import.meta.url));
const said = execFileSync("bash", ["-c", 'source "$1"; post_install', "bash", hooks], { encoding: "utf8" });

// pbd refuses to start while the daemon it replaced is still running, though its package is gone.
const stop = said.indexOf("systemctl stop power-profiles-daemon.service");
assert.ok(stop >= 0, "says to stop the old daemon");
assert.ok(stop < said.indexOf("systemctl enable --now pbd.service"), "before enabling pbd");
console.log("ok: packaging messages");
