// The shell's sounds. utils/Synth.js calculates them, and they are kept as files in ~/.cache/wernixshell so that each is
// worked out only once. play("insert") plays one, if Settings > Audio > Sounds allows its group. What plays when is in
// modules/sounds/SoundEvents.qml and next to a few actions.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../utils/Synth.js" as Synth

Singleton {
    id: root
    readonly property bool ready: true
    readonly property var all: Object.keys(Synth.sounds).map(name => ({ name, label: Synth.sounds[name].label, group: Synth.sounds[name].group }))
    readonly property var themes: Object.keys(Synth.themes).map(value => ({ value, label: Synth.themes[value].label }))
    readonly property string folder: Paths.cache + "/sounds-" + Synth.version(Settings.sounds.theme)
    onFolderChanged: { made = {}; queue = []; look.start(); }       // another theme: make them all again
    property var made: ({})            // the names that have a file
    property var queue: []             // names still to make
    property string making: ""
    property string wanted: ""         // to play as soon as it is made
    property var last: ({})            // when each was last played

    // `always`: also when the sounds or its group are off (a timer you set yourself, the buttons in Settings).
    function play(name, always) {
        if (!Synth.sounds[name] || (!always && (!Settings.sounds.on || GameMode.on || !Settings.sounds[Synth.sounds[name].group]))) return;
        const now = Date.now();
        if (now - (last[name] ?? 0) < 120) return;                // five windows at once make one sound
        last[name] = now;
        if (!made[name]) { wanted = name; queue = [name, ...queue.filter(q => q !== name)]; next(); return; }
        const loud = Settings.sounds.volume;
        Quickshell.execDetached(["pw-play", "--media-role", "Notification", "--volume", (loud * loud).toFixed(3), folder + "/" + name + ".wav"]);
    }
    function next() {
        if (making !== "" || queue.length === 0 || !look.done) return;
        making = queue[0]; queue = queue.slice(1);
        file.path = folder + "/" + making + ".wav";
        work.steps = Synth.wavSteps(making, Settings.sounds.theme);
        work.start();
    }
    function finished(good) {
        const name = making; making = "";
        if (good && file.path.startsWith(folder + "/")) { made[name] = true; if (wanted === name) { wanted = ""; last[name] = 0; play(name, true); } }
        pause.restart();
    }
    // Works for 6 ms of every 20, so the screen stays smooth. One you are waiting for is worked out at once.
    Timer {
        id: work
        property var steps: null
        interval: 14; repeat: true
        onTriggered: {
            const until = Date.now() + (root.wanted !== "" ? 2000 : 6);
            let step;
            do step = steps.next(); while (!step.done && Date.now() < until);
            if (step.done) { stop(); file.setData(step.value); }
        }
    }
    FileView { id: file; printErrors: false; preload: false; onSaved: root.finished(true); onSaveFailed: root.finished(false) }
    Timer { id: pause; interval: 20; onTriggered: root.next() }      // one at a time

    // Once: throw away the files of an older version and see which are there.
    Process {
        id: look
        property bool done: false
        property string asked: ""
        function start() { done = false; if (running) return; asked = root.folder; running = true; }
        Component.onCompleted: if (!running) start()
        command: ["sh", "-c", 'mkdir -p "$1" || exit; for d in "${1%/*}"/sounds-*; do [ "$d" = "$1" ] || rm -rf "$d"; done; ls "$1"', "sh", asked]
        stdout: StdioCollector {
            onStreamFinished: {
                if (look.asked !== root.folder) { Qt.callLater(look.start); return; }       // changed meanwhile
                const have = text.split("\n").filter(f => f.endsWith(".wav")).map(f => f.slice(0, -4));
                for (const name of have) root.made[name] = true;
                root.queue = [...root.queue, ...root.all.map(s => s.name).filter(n => !have.includes(n) && !root.queue.includes(n))];
                look.done = true;
                root.next();
            }
        }
    }

    // qs -c wernixshell ipc call sounds play insert
    IpcHandler {
        target: "sounds"
        function play(name: string): void { root.play(name, true); }
        function list(): string { return root.all.map(s => s.name).join("\n"); }
    }
}
