// The first-run wizard's state: whether it is open and whether you have seen it. "Seen" is a file in the state folder
// (~/.local/state/wernixshell/onboarded); delete it, or use Settings > About > Welcome tour, to see the wizard again.
//   qs -c wernixshell ipc call onboarding open
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root
    property bool open: false
    property bool loaded: false          // the flag file has been looked for
    property bool seen: true             // true until we know the file is missing
    property int step: 0

    function show() { step = 0; open = true; }
    function finish() {
        open = false; seen = true;
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$1" && date > "$1/onboarded"', "sh", Paths.state]);
    }

    FileView {
        path: Paths.state + "/onboarded"
        printErrors: false
        onLoaded: { root.seen = true; root.loaded = true; }
        onLoadFailed: { root.seen = false; root.loaded = true; }        // no file yet: first run
    }
    // First run: open the wizard a few seconds after the shell has started and its settings are read.
    Timer {
        interval: 3500; running: root.loaded && !root.seen && !root.open && Settings.ready
        onTriggered: root.show()
    }

    IpcHandler {
        target: "onboarding"
        function open(): void { root.show(); }      // `call onboarding show` is read by qs as its own `show`
    }
}
