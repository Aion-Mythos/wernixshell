// Reads the text in a part of the screen and copies it. grim takes the picture and hands it to tesseract through a pipe,
// so it is never a file; the text goes to wl-copy the same way. services/Capture.qml lets you choose the area first.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "../utils/ScreenText.js" as Read

Singleton {
    id: root
    property var programs: []                // which of grim, slurp, tesseract and wl-copy are there
    property var installed: []               // the languages tesseract has here
    property bool deaf: false                // tesseract is there but does not even list its languages
    readonly property string systemLocale: Read.systemLocale(Qt.locale().name, Quickshell.env("LC_ALL"), Quickshell.env("LC_MESSAGES"), Quickshell.env("LANG"))
    readonly property string systemLanguage: Read.ofLocale(systemLocale)
    readonly property var languages: Read.languages(Settings.capture.textLanguages, systemLocale, installed)
    readonly property string missing: deaf ? "tesseract does not answer" : Read.missing(programs, installed)      // "": ready to read
    readonly property bool reading: area !== null

    property var area: null                  // what is being read: { grim, width, height }
    property int waiting: 0                  // ways of reading that are still busy
    property int photographing: 0            // and that still need the screen as it is
    property string failure: ""
    property var tables: []
    signal looked()                          // find() is done
    signal taken()                           // the screen may change again

    function name(code: string): string { return Read.languageName(code); }
    function find(): void { finder.running = true; }

    function read(where): void {
        stop();
        area = where; tables = []; failure = ""; waiting = photographing = readers.count;
        for (let i = 0; i < readers.count; i++) readers.objectAt(i).running = true;
        slow.restart();
    }
    function stop(): void {
        slow.stop();
        for (let i = 0; i < readers.count; i++) readers.objectAt(i).running = false;
        area = null;
    }

    // One program after the other on a line each, then the languages.
    Process {
        id: finder
        running: true
        command: ["sh", "-c", 'for p in grim slurp tesseract wl-copy; do command -v $p >/dev/null && echo $p; done; echo --; command -v tesseract >/dev/null || exit 0\n'
                  + 'timeout -k 1 5 tesseract --list-langs 2>&1; [ $? -lt 124 ] || echo --']
        stdout: StdioCollector {
            onStreamFinished: {
                const [programs, languages, late] = text.split(/^--$/m);
                root.programs = programs.trim().split("\n");
                root.installed = Read.installed(languages ?? "");
                root.deaf = late !== undefined;
                root.looked();
            }
        }
    }

    // grim does the enlarging. Its failure is told on stderr, because the exit code is tesseract's. 124 and 137: out of time.
    readonly property string script: '{ timeout 10 grim -s "$1" -g "$2" -t ppm - || echo "no picture" >&2; echo taken >&2; } |\n'
        + 'setpriv --pdeathsig TERM timeout -k 2 "$5" setpriv --pdeathsig KILL tesseract stdin stdout --dpi 300 -l "$3" --psm "$6" -c "thresholding_method=$4" -c tessedit_create_tsv=1'
    Instantiator {
        id: readers
        model: Read.WAYS
        delegate: Process {
            id: reader
            required property string modelData
            property var of: null            // the area it was started for: after stop() its end means nothing
            property bool taken: false
            property bool shot: true
            property string lastLine: ""
            environment: ({ OMP_THREAD_LIMIT: "2" })
            command: ["setpriv", "--pdeathsig", "TERM", "sh", "-c", root.script, "sh", Read.scale(root.area?.width ?? 1, root.area?.height ?? 1), root.area?.grim ?? "",
                      root.languages.join("+"), modelData, Read.patience(root.area?.width ?? 1, root.area?.height ?? 1),
                      Read.layout(root.area?.width ?? 1, root.area?.height ?? 1)]
            onStarted: { of = root.area; taken = false; shot = true; lastLine = ""; }
            stdout: StdioCollector { id: table }
            stderr: SplitParser {
                onRead: line => {
                    if (line === "taken") reader.pictureTaken();
                    else if (line === "no picture") reader.shot = false;
                    else if (line.trim() !== "") reader.lastLine = line;
                }
            }
            function pictureTaken() {
                if (taken || of !== root.area || of === null) return;
                taken = true;
                if (--root.photographing === 0) root.taken();
            }
            onExited: code => {
                if (of !== root.area || of === null) return;
                pictureTaken();
                if (code === 0 && shot) root.tables.push(table.text);
                else root.failure = code === 124 || code === 137 ? "tesseract took too long" : !shot ? "Could not take the picture" : lastLine;
                if (--root.waiting === 0) root.finish();
            }
        }
    }
    Timer { id: slow; interval: 1500; onTriggered: Toasts.show("title", "Reading the text…") }

    function finish(): void {
        slow.stop();
        area = null;
        find();                              // a language may have been installed or removed: the next time uses it
        if (tables.length === 0) {
            Toasts.show("error", "Could not read the text", failure, "warning");
            return;
        }
        const text = Read.best(tables);
        tables = [];
        if (text === "") Toasts.show("title", "No text found", "Try again with only the text in the area.");
        else if (copier.running) Toasts.show("error", "Could not copy the text", "", "warning");
        else { copier.text = text; copier.stdinEnabled = true; copier.running = true; }
    }
    // wl-copy buffers its input in a file it deletes at once: keep that in the private runtime folder. It stays behind to
    // serve the clipboard, so it must not hold on to our output.
    Process {
        id: copier
        property string text: ""
        command: ["sh", "-c", 'TMPDIR="${XDG_RUNTIME_DIR:-/tmp}" timeout 10 wl-copy --type text/plain >/dev/null 2>&1']
        onStarted: { write(text); stdinEnabled = false; }
        onExited: code => {
            if (code === 0) Toasts.show("content_copy", "Text copied", Read.firstWords(text));
            else Toasts.show("error", "Could not copy the text", "", "warning");
            text = "";
        }
    }
}
