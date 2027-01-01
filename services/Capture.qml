// Screenshots, screen recording, picking a colour and copying text (services/ScreenText reads it). grim, gpu-screen-recorder and hyprpicker do the work, slurp lets you
// choose the area or window. The capture menu, the bar and keybinds all go through here.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config
import qs.services
import "../utils/Capture.js" as Format

Singleton {
    id: root
    property bool open: false                // the menu is open
    property bool menuShowing: false         // written by the menu: some of it is still on screen (closing animation)
    property bool locked: false              // written by the lock screen: nothing may be chosen on a locked screen
    readonly property string monitor: Hyprland.focusedMonitor?.name ?? ""
    property var installed: []               // which of the programs below are there
    readonly property bool canShoot: installed.includes("grim") && installed.includes("slurp")
    readonly property bool canRecord: installed.includes("gpu-screen-recorder") && installed.includes("slurp")
    readonly property bool canPick: installed.includes("hyprpicker")

    // What is being captured, from the click until the program that does it starts: { kind, area, fading, cancelled, target }
    property var job: null
    readonly property bool busy: job !== null || (unfinished && !recording)
    readonly property bool unfinished: recorder.running      // a recording is starting, running or being finished
    readonly property bool finishing: recorder.running && recorder.stopping
    readonly property bool recording: recorder.running && recorder.file !== "" && !recorder.stopping
    readonly property int seconds: recording ? Math.max(0, Math.floor((now - recorder.since) / 1000)) : 0
    readonly property string time: Format.duration(seconds)
    property real now: 0
    Timer { interval: 250; repeat: true; running: root.recording; onTriggered: root.now = Date.now() }

    function toggle(): void { if (open || (job === null && !locked)) open = !open; }      // not into the picture being taken
    function shoot(area: string): void {
        if (!["area", "window", "screen"].includes(area)) console.warn("capture: no such screenshot area:", area);
        else if (!canShoot) fail("Screenshots need grim and slurp");
        else begin("shoot", area);
    }
    function record(area, sound): void {      // sound: left out, the setting decides
        if (!["area", "screen"].includes(area)) console.warn("capture: no such recording area:", area);
        else if (!canRecord) fail("Recording needs gpu-screen-recorder and slurp");
        else if (!recorder.running) begin("record", area, sound);
    }
    // One key starts and stops a recording.
    function toggleRecord(area: string, sound: bool): void {
        if (unfinished || job?.kind === "record") stop();
        else record(area, sound);
    }
    function pick(): void {
        if (!canPick) fail("Picking a colour needs hyprpicker");
        else begin("pick", "");
    }
    // Choose an area and get the text in it. What is missing may have been installed since, so look again before saying so.
    property bool textAsked: false
    property bool textNext: false            // asked while a picture is being taken: begins after it
    onJobChanged: if (job === null && textNext) { textNext = false; Qt.callLater(copyText); }
    function copyText(): void {
        if (locked) return;
        if (job !== null && job.target !== null && ["text", "shoot"].includes(job.kind)) textNext = true;
        if (busy) return;
        ScreenText.stop();                   // asked again while it still reads: this one counts
        if (ScreenText.missing === "") begin("text", "area");
        else { textAsked = true; ScreenText.find(); }
    }
    Connections {
        target: ScreenText
        function onLooked() {
            if (!root.textAsked) return;
            root.textAsked = false;
            if (ScreenText.missing === "") root.begin("text", "area"); else root.fail("Cannot read text yet", ScreenText.missing);
        }
        function onTaken() { if (root.job?.kind === "text") root.job = null; }
    }
    function stop(): void {
        if (job?.kind === "record") { job.cancelled = true; select.running = false; }      // nothing is being recorded yet
        else if (recorder.running && !recorder.stopping) { recorder.stopping = true; recorder.asked = 0; recorder.signal(15); insist.restart(); }
    }
    function fail(title, body) { Toasts.show("error", title, body, "warning"); }

    onOpenChanged: if (open) { find.running = true; ScreenText.find(); }         // something may have been installed since
    Process {
        id: find
        running: true
        command: ["sh", "-c", 'for p; do command -v "$p" >/dev/null && echo "$p"; done', "sh", "grim", "slurp", "gpu-screen-recorder", "hyprpicker", "swappy", "notify-send"]
        stdout: StdioCollector { onStreamFinished: root.installed = text.trim().split("\n") }
    }

    // ---------- before the capture: the menu goes, then you choose ----------
    function begin(kind, area, sound) {
        if (busy || (locked && area !== "screen")) return;
        job = { kind, area, fading: open || menuShowing, cancelled: false, target: null, sound };
        open = false;
        if (menuShowing) menuLimit.restart(); else choose();
    }
    onLockedChanged: if (locked && job !== null && job.area !== "screen") { job.cancelled = true; select.running = false; }
    onMenuShowingChanged: if (!menuShowing && menuLimit.running) { menuLimit.stop(); choose(); }
    Timer { id: menuLimit; interval: 1000; onTriggered: root.choose() }          // a menu that never closes must not block this

    function choose() {
        if (job.cancelled) { job = null; return; }
        if (job.area === "window") { windows.running = true; return; }
        if (job.area === "area") {
            // slurp first reads boxes to its end; Quickshell leaves that input open, so without /dev/null it would wait for ever.
            select.command = ["setpriv", "--pdeathsig", "TERM", "sh", "-c", "exec slurp </dev/null"];
            select.running = true;
            return;
        }
        if (monitor === "") { job = null; fail("Hyprland did not say which screen you are on"); return; }
        job.target = { grim: ["-o", monitor], recorder: monitor };
        if (job.fading) fades.running = true; else capture();
    }
    Process {
        id: windows
        command: ["sh", "-c", 'printf "[%s,%s]" "$(hyprctl clients -j)" "$(hyprctl monitors -j)"']
        stdout: StdioCollector { id: windowList }
        onExited: {
            if (root.job.cancelled) { root.job = null; return; }
            let boxes = "";
            try { boxes = Format.windowBoxes(...JSON.parse(windowList.text)); } catch (e) { console.warn("capture: hyprctl:", e); }
            if (boxes === "") { root.job = null; root.fail("No window to capture"); return; }
            select.command = ["setpriv", "--pdeathsig", "TERM", "sh", "-c", 'exec slurp -r <<END\n$1\nEND', "sh", boxes];
            select.running = true;
        }
    }
    Process {
        id: select
        stdout: StdioCollector { id: selected }
        stderr: StdioCollector { id: selectError }
        onExited: code => {
            const area = Format.selection(selected.text);
            if (code === 0 && area && !root.job.cancelled) {
                root.job.target = { grim: ["-g", area.grim], recorder: area.recorder, area };
                fades.running = true;
                return;
            }
            if (code !== 0 && !root.job.cancelled && !selectError.text.includes("selection cancelled")) root.fail("Could not select an area", selectError.text.trim());
            root.job = null;
        }
    }
    // Hyprland fades a closed layer out, so the menu or slurp's shade would still be in the picture.
    Process {
        id: fades
        command: ["hyprctl", "animations", "-j"]
        stdout: StdioCollector { id: animations }
        onExited: { settle.interval = Format.fadeOut(animations.text) + 50; settle.restart(); }
    }
    Timer { id: settle; onTriggered: root.capture() }

    function capture() {
        const { kind, target, cancelled, sound } = job;
        if (cancelled) { job = null; return; }
        if (kind === "pick") { picker.running = true; return; }
        if (kind === "text") { ScreenText.read(target.area); return; }
        if (kind === "shoot") {
            shot.command = ["sh", "-c", root.place + root.shotScript, "sh", "PICTURES", "Pictures", "Screenshots", Format.fileName("Screenshot", new Date(), "png"), ...target.grim];
            shot.running = true;
            return;
        }
        recorder.file = ""; recorder.kept = false; recorder.stopping = false; recorder.error = ""; recorder.lastLine = "";
        recorder.command = ["setpriv", "--pdeathsig", "TERM", "sh", "-c", root.place + root.recordScript, "sh", "VIDEOS", "Videos", "Recordings", Format.fileName("Recording", new Date(), "mp4"),
                            "gpu-screen-recorder", "-w", target.recorder, "-f", "60", "-v", "no", ...((sound ?? Settings.capture.sound) ? ["-a", "default_output"] : [])];
        recorder.running = true;
        job = null;
    }

    // Turns the first four arguments (the XDG folder, its usual name, our folder in it, the file name) into $f, a new file
    // in a folder that exists. xdg-user-dir answers with the home folder when that one is not set.
    readonly property string place: 'd=$(xdg-user-dir "$1" 2>/dev/null); [ "${d%/}" != "${HOME%/}" ] && [ -n "$d" ] || d=$HOME/$2; d=$d/$3; mkdir -p "$d" || exit 1; '
        + 'f=$d/$4; n=1; while [ -e "$f" ]; do n=$((n + 1)); f="$d/${4%.*} ($n).${4##*.}"; done; shift 4\n'

    // ---------- screenshot ----------
    // Exit code 2: saved, but not copied. wl-copy stays behind to serve the clipboard, so it must not hold on to our output.
    readonly property string shotScript: 'grim "$@" "$f" || { rm -f "$f"; exit 1; }; printf "%s" "$f"; wl-copy --type image/png <"$f" >/dev/null 2>&1 || exit 2'
    Process {
        id: shot
        stdout: StdioCollector { id: shotFile }
        stderr: StdioCollector { id: shotError }
        onExited: code => {
            root.job = null;
            if (shotFile.text === "") root.fail("Could not take the screenshot", shotError.text.trim());
            else root.notify(code === 0 ? "Screenshot copied and saved" : "Screenshot saved, but not copied", shotFile.text, true);
        }
    }

    // ---------- recording ----------
    // Signals to this script: TERM finishes the recording, USR1 and USR2 insist with TERM and KILL. The recorder gets INT, the
    // signal its manual gives for that, once it has made its file; before that it is deaf to INT (sh starts background
    // programs that way). A shell reload kills the script outright: pdeathsig then ends the recorder with TERM, which also
    // leaves a playable file. A file under 1 kB has a header but no picture.
    readonly property string recordScript: 'setpriv --pdeathsig TERM "$@" -o "$f" >/dev/null & p=$!\n'
        + 'finish() { again=1; if [ -e "$f" ]; then kill -INT $p; else kill -TERM $p; fi; }\n'
        + 'trap finish TERM; trap "again=1; kill -TERM $p" USR1; trap "again=1; kill -KILL $p" USR2\n'
        + 'while [ ! -e "$f" ] && kill -0 $p 2>/dev/null; do sleep 0.1; done\n'
        + '[ ! -e "$f" ] || printf "file %s\\n" "$f"\n'
        + 'again=1; while [ -n "$again" ]; do again=; wait $p; c=$?; [ $c = 127 ] || code=$c; done\n'       // a signal ends `wait` early; 127: already gone, the code is known
        + 'find "$f" -size -1024c -delete 2>/dev/null; [ ! -e "$f" ] || echo kept; exit $code'
    Process {
        id: recorder
        property string file: ""             // set once it is really recording
        property real since: 0
        property bool kept: false            // it left a file with something in it
        property bool stopping: false
        property int asked: 0
        property string error: ""
        property string lastLine: ""         // from mkdir and the like, for when the recorder itself gave no reason
        stdout: SplitParser {
            onRead: line => {
                if (line === "kept") { recorder.kept = true; return; }
                root.now = recorder.since = Date.now();
                recorder.file = line.slice(5);
            }
        }
        stderr: SplitParser { onRead: line => { if (line.startsWith("gsr error: ")) recorder.error = line.slice(11); else recorder.lastLine = line; } }
        onExited: code => {
            insist.stop();
            if (code === 0 && kept) root.notify("Recording saved", file, false);
            else if (kept) root.fail("The recording ended early", [error, "What was recorded is in " + file].filter(t => t !== "").join(". "));
            else if (!stopping || error !== "" || (code !== 0 && file !== "")) root.fail("Could not record the screen", error || lastLine);      // else: stopped before the first picture
        }
    }
    // A long recording can take a while to finish. Ask again after 15 s in another way, and end it for good after 30.
    Timer { id: insist; interval: 15000; onTriggered: if (recorder.asked++ === 0) { recorder.signal(10); restart(); } else recorder.signal(12) }

    // ---------- colour ----------
    Process {
        id: picker
        command: ["setpriv", "--pdeathsig", "TERM", "hyprpicker", "--format=hex", "--no-fancy"]
        stdout: StdioCollector { id: picked }
        stderr: StdioCollector { id: pickError }
        onExited: code => {
            root.job = null;
            const colour = Format.colour(picked.text);
            if (colour !== "") {
                Quickshell.execDetached(["wl-copy", "--", colour]);
                Toasts.show("palette", colour, "Copied to the clipboard");
            } else if (code !== 0 && code !== 2) root.fail("Could not pick a colour", pickError.text.trim());       // 2: Escape
        }
    }

    // ---------- the notification ----------
    function notify(title, file, picture) {
        const name = file.slice(file.lastIndexOf("/") + 1);
        if (picture) Sounds.play("shutter");
        if (!installed.includes("notify-send")) { Toasts.show(picture ? "image" : "movie", title, name); return; }
        const args = picture ? ["--hint=string:image-path:" + Paths.url(file)] : ["--app-icon=video-x-generic"];
        args.push("--action=open=Open");
        if (picture && installed.includes("swappy")) args.push("--action=edit=Edit");
        notification.createObject(root, { file, args: [...args, "--action=folder=Show in folder", "--", title, name] });
    }
    // notify-send waits for a click for as long as the notification exists, and the history keeps it for days. INT after 10
    // minutes makes it take its buttons back. Both setpriv are needed: a reload kills only the first process.
    Component {
        id: notification
        Process {
            property string file
            property var args
            running: true
            command: ["setpriv", "--pdeathsig", "TERM", "timeout", "--signal=INT", "600", "setpriv", "--pdeathsig", "TERM", "notify-send", "--app-name=Wernix Shell", ...args]
            stdout: StdioCollector { id: clicked }
            onExited: {
                const action = clicked.text.trim();
                if (action === "open") Quickshell.execDetached(["xdg-open", file]);
                else if (action === "edit") Quickshell.execDetached(["swappy", "-f", file]);
                else if (action === "folder") QuickSearch.showInFolder(file);
                destroy();
            }
        }
    }

    // qs -c wernixshell ipc call capture screenshot area   (for a keybind)
    IpcHandler {
        target: "capture"
        function toggle(): void { root.toggle(); }
        function screenshot(area: string): void { root.shoot(area); }
        function record(area: string): void { root.record(area); }
        function stop(): void { root.stop(); }
        function toggleRecord(area: string, sound: bool): void { root.toggleRecord(area, sound); }
        function pick(): void { root.pick(); }
        function text(): void { root.copyText(); }
    }
}
