// Your git projects, the servers that run on this computer and the busiest programs, for the Work view of the Today drawer, the
// dashboard and Quick. Nothing runs in the background: projects are read when Quick or the view opens, the rest only while it shows.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "../utils/QuickSources.js" as Sources
import "../utils/Work.js" as Read

Singleton {
    id: root
    readonly property bool shown: TodayState.open && TodayState.view === 1
    property var projects: []                // see utils/Work.js for what is in these
    property var servers: []
    property var programs: []
    property bool scanned: false

    function refresh() { scan.running = true; }
    onShownChanged: if (shown) refresh()
    Component.onCompleted: refresh()
    Connections { target: QuickState; function onOpenChanged() { if (QuickState.open && Settings.quick.on("projects")) root.refresh(); } }

    function openTerminal(project) {
        Quickshell.execDetached({ command: Sources.terminalCommand(Settings.quick.terminal, 'exec "${SHELL:-sh}"', false), workingDirectory: project.path });
    }

    // Ask a program to close, never by force. A process number can have gone to another program since it was read, so each one
    // is checked again: still yours, and still that name.
    function end(program) {
        Quickshell.execDetached(["sh", Quickshell.shellPath("utils/end-program.sh"), program.name, ...program.pids.map(String)]);
    }

    Process {
        id: scan
        command: ["sh", Quickshell.shellPath("utils/projects.sh"), ...Read.folders(Settings.work.folders, Paths.home)]
        stdout: StdioCollector { onStreamFinished: { root.projects = Read.projects(text); root.scanned = true; } }
    }
    Timer { interval: 4000; repeat: true; triggeredOnStart: true; running: root.shown; onTriggered: ports.running = true }
    Timer { interval: 4000; repeat: true; triggeredOnStart: true; running: DashboardState.showing && Settings.dashboard.side === "programs"; onTriggered: busiest.running = true }
    Process { id: ports; command: ["ss", "-tlnpH"]; stdout: StdioCollector { onStreamFinished: root.servers = Read.servers(text) } }
    Process {
        id: busiest
        command: ["sh", "-c", "nproc; LC_ALL=C exec top -b -n 2 -d 1.5 -w 200"]
        stdout: StdioCollector { onStreamFinished: root.programs = Read.programs(text, 20, Quickshell.env("USER") ?? "") }
    }
}
