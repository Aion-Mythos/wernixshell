// Displays: the resolution, refresh rate and scale of each monitor (Settings > Display). A change is tried first and
// goes back by itself unless you keep it, so a mode your screen cannot show never locks you out. Kept choices are saved
// in shell.json and applied over the Hyprland config; a monitor without one is left to that config.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config
import "../utils/Monitors.js" as Monitors

Singleton {
    id: root
    property var monitors: []              // `hyprctl monitors -j`
    property var trial: null               // the change being tried: { name, mode, scale, oldMode, oldScale }
    property int secondsLeft: 0

    function saved(name) { return Settings.get("display", "monitors")[name]; }

    function apply(name, mode, scale) {
        const m = monitors.find(m => m.name === name);
        const code = m ? Monitors.lua(m, mode, scale) : "";
        if (code === "") return;
        Quickshell.execDetached(["hyprctl", "eval", code]);
        reread.restart();
    }
    function change(m, mode, scale) {
        if (trial && trial.name !== m.name) revert();
        const old = trial ?? { oldMode: Monitors.currentMode(m), oldScale: m.scale };
        trial = { name: m.name, mode, scale, oldMode: old.oldMode, oldScale: old.oldScale };
        secondsLeft = 15;
        countdown.restart();
        apply(m.name, mode, scale);
    }
    function keep() {
        const t = trial;
        if (!t) return;
        countdown.stop();
        trial = null;
        save(t.name, { mode: t.mode, scale: t.scale });
    }
    function revert() {
        const t = trial;
        if (!t) return;
        countdown.stop();
        trial = null;
        apply(t.name, t.oldMode, t.oldScale);
    }
    function save(name, value) {
        const all = Object.assign({}, Settings.get("display", "monitors"));
        if (value) all[name] = value; else delete all[name];
        Settings.set("display", "monitors", all);
    }
    // Forget your choice; the reload puts the Hyprland config's own values back.
    function forget(name) {
        revert();
        save(name, null);
        Quickshell.execDetached(["hyprctl", "reload"]);
    }

    // At start, after a Hyprland reload and when a monitor is plugged in: put the saved choices back.
    property bool restoring: false
    function restore() { restoring = true; reread.restart(); }
    function restoreSaved() {
        for (const m of monitors) {
            const s = saved(m.name);
            // Another screen on the same plug may not have the saved mode.
            if (!s || trial?.name === m.name || !Monitors.modes(m).includes(s.mode)) continue;
            if (s.mode !== Monitors.currentMode(m) || Math.abs(s.scale - m.scale) > 0.01) apply(m.name, s.mode, s.scale);
        }
    }

    Timer {
        id: countdown
        interval: 1000; repeat: true
        onTriggered: if (--root.secondsLeft <= 0) root.revert()
    }
    Timer { id: reread; interval: 400; onTriggered: read.running = true }     // Hyprland needs a moment to switch
    Process {
        id: read
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = [];
                try { list = JSON.parse(text); } catch (e) { return; }
                if (JSON.stringify(list) !== JSON.stringify(root.monitors)) root.monitors = list;
                if (root.restoring && Settings.ready) { root.restoring = false; root.restoreSaved(); }
            }
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["configreloaded", "monitoradded"].includes(event.name)) root.restore();
            else if (event.name === "monitorremoved") reread.restart();
        }
    }
    Connections { target: Settings; function onReadyChanged() { root.restore(); } }
    Component.onCompleted: restore()
}
