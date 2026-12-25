pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../utils/Pbd.js" as P

// pbd, the battery-aware power daemon (pbd/ in the repository): what it knows that UPower does not. Read on demand with
// refresh(); `running` stays false when pbd is not there, and asking never starts it.
Singleton {
    id: root
    property var data: null
    readonly property bool running: data !== null
    readonly property int timeLeft: data?.TimeLeft ?? -1          // seconds above the learned cutoff
    readonly property real health: data?.Health ?? -1             // 0..1
    readonly property string reason: data?.Reason ?? ""
    readonly property string profile: data?.ActiveProfile ?? ""
    readonly property bool manual: (data?.HoldDescription ?? "") !== ""   // a mode chosen by hand

    function refresh() { get.running = true; }

    Process {
        id: get
        readonly property var names: ["TimeLeft", "Health", "Reason", "ActiveProfile", "HoldDescription"]
        command: ["busctl", "--system", "--auto-start=no", "--json=short", "get-property", "org.wernix.Pbd1", "/org/wernix/Pbd1", "org.wernix.Pbd1", ...names]
        stdout: StdioCollector { onStreamFinished: root.data = P.props(text, get.names) }
    }
    Component.onCompleted: refresh()
}
