// Run: node tests/hold.test.mjs  (needs Qt 6's qmltestrunner; skipped without it)
// The hold on power buttons: it takes 700 ms, letting go cancels it, and key auto-repeat does not restart it. HoldFill.qml
// is loaded beside an empty CutShape, because the real one needs Quickshell.
import { copyFileSync, existsSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";

const runner = process.env.QMLTESTRUNNER || "/usr/lib/qt6/bin/qmltestrunner";
if (!existsSync(runner)) { console.log("skipped: no qmltestrunner"); process.exit(0); }
const dir = mkdtempSync(join(tmpdir(), "hold-"));
copyFileSync("components/HoldFill.qml", join(dir, "HoldFill.qml"));
writeFileSync(join(dir, "CutShape.qml"), `import QtQuick
Item { property color fill; property color line; property real topLeft; property real topRight; property real bottomRight; property real bottomLeft }`);
writeFileSync(join(dir, "tst_hold.qml"), `import QtQuick
import QtTest
Item {
    width: 100; height: 40
    HoldFill { id: hold }
    SignalSpy { id: done; target: hold; signalName: "done" }
    TestCase {
        name: "Hold"; when: windowShown
        function init() { hold.held = false; hold.keyDown = false; done.clear(); }
        function test_full_hold_fires_once() {
            hold.held = true; wait(500); compare(done.count, 0);
            wait(500); compare(done.count, 1);
            wait(300); compare(done.count, 1);
        }
        function test_release_cancels() {
            hold.held = true; wait(400); hold.held = false; compare(hold.progress, 0);
            hold.held = true; wait(400); hold.held = false; wait(500); compare(done.count, 0);
        }
        function test_keys() {
            const e = (key, repeat) => ({ key: key, isAutoRepeat: repeat });
            verify(!hold.key(e(Qt.Key_A, false), true)); compare(hold.keyDown, false);
            verify(hold.key(e(Qt.Key_Space, false), true)); wait(400);
            hold.key(e(Qt.Key_Space, true), false); hold.key(e(Qt.Key_Space, true), true);
            tryCompare(done, "count", 1, 600);
            hold.key(e(Qt.Key_Space, false), false); compare(hold.progress, 0);
        }
    }
}`);
const run = spawnSync(runner, ["-input", join(dir, "tst_hold.qml")], { encoding: "utf8", env: { ...process.env, QT_QPA_PLATFORM: "offscreen" }, timeout: 60000 });
rmSync(dir, { recursive: true, force: true });
if (run.status !== 0) { console.log(`FAIL hold:\n${run.stdout}${run.stderr}`); process.exit(1); }
console.log("ok hold");
