// The Packages window: whether it is open, and the wrx commands it runs. They live here so closing the window does not
// stop an install half way. Passwords are asked by your polkit agent.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../utils/Wrx.js" as Wrx
import "../utils/QuickSources.js" as Sources

Singleton {
    id: root
    property bool open: false
    property string problem: ""              // why wrx cannot be used, or ""
    property var results: []
    property var snapshots: []
    property string log: ""
    property string status: ""
    property string term: ""
    property string done: ""                  // what to say when the running action succeeds
    readonly property bool busy: action.running
    readonly property bool searching: finder.running

    function toggle() { open = !open; }
    onOpenChanged: if (open) { check.running = true; lister.running = true; }

    function search(text) {
        const t = text.trim();
        if (t === "" || t.startsWith("-") || finder.running) return;
        term = t;
        status = "";
        find();
    }
    // Also run after an action, to show what changed; what the action said stays.
    function find() {
        if (finder.running) return;
        finder.command = ["wrx", "search", term];
        finder.running = true;
    }
    function install(name) { run(["wrx", "install", "-y", name], "Installed " + name); }
    function remove(name) { run(["wrx", "remove", "-y", name], "Removed " + name); }
    function snap(name) { if (Wrx.validName(name)) run(["wrx", "snap", name], "Snapshot " + name + " taken"); }
    function fallback(name) { run(["wrx", "fallback", name], "Restart the computer to start " + name); }
    // An update asks questions and needs sudo for the last step, so it runs in a terminal.
    function update() { Quickshell.execDetached(Sources.terminalCommand(Settings.quick.terminal, "wrx update")); }

    function run(command, message) {
        if (action.running) return;
        done = message;
        log = "";
        status = "Working…";
        // one stream, so errors show where they happen
        action.command = ["sh", "-c", 'exec "$@" 2>&1', "sh"].concat(command);
        action.running = true;
    }

    Process {
        id: check
        command: ["sh", "-c", "command -v wrx >/dev/null || exit 2; test -S /run/wrx.sock || exit 3"]
        onExited: code => root.problem = code === 0 ? "" : code === 3 ? "The wrx helper is not running. Start it: sudo systemctl enable --now wrxd" : "wrx is not installed."
    }
    Process {
        id: finder
        stdout: StdioCollector {
            onStreamFinished: {
                root.results = Wrx.packages(text, root.term);
                if (root.results.length === 0 && root.status === "") root.status = "Nothing found for " + root.term;
            }
        }
    }
    Process {
        id: lister
        command: ["wrx", "snaps"]
        stdout: StdioCollector { onStreamFinished: root.snapshots = Wrx.snapshots(text) }
    }
    Process {
        id: action
        stdout: SplitParser { onRead: line => root.log = (root.log + line + "\n").slice(-4000) }
        onExited: code => {
            root.status = code === 0 ? root.done : "That did not work. See the messages below.";
            lister.running = true;
            if (root.term !== "") root.find();
        }
    }
}
