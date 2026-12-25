// The drives, cards and discs you can take out again, and how to do that safely. The list is read when Quick opens and
// when something is plugged in or out.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../utils/Udev.js" as Read

Singleton {
    id: root
    property var list: []              // see drives() in utils/Udev.js
    property string leaving: ""        // the path being ejected: its own "taken out" event says nothing new
    readonly property bool busy: work.running
    signal arrived()                   // one was plugged in and can be shown
    property bool expecting: false
    function refresh() { scan.running = true; }
    Component.onCompleted: refresh()
    function plugged() { expecting = true; settle.restart(); }
    Timer { id: settle; interval: 1200; onTriggered: root.refresh() }         // its partitions and their names come a moment later
    function found(drives) {
        const fresh = expecting && drives.some(d => !list.some(o => o.path === d.path));
        expecting = false; list = drives;
        if (fresh) arrived();
        if (drives.length === 0 && PopoutState.current === "drives") PopoutState.close();
    }

    // Show what is on it in the file manager; it is mounted first if it was not yet.
    function open(drive) {
        if (opener.running) return;
        opener.drive = drive;
        opener.command = ["sh", "-c", 'at() { findmnt -nfo TARGET --source "$1"; }; [ -n "$(at "$1")" ] || udisksctl mount --no-user-interaction -b "$1" >/dev/null || exit 1; f=$(at "$1"); [ -n "$f" ] && { setsid -f xdg-open "$f" >/dev/null 2>&1; exit 0; }', "sh", drive.main];
        opener.running = true;
    }
    Process {
        id: opener
        property var drive: null
        stderr: StdioCollector { id: why }
        onExited: code => { if (code !== 0) Toasts.show("usb", "Could not open " + drive.name, why.text.trim().split("\n").pop(), "warning"); root.refresh(); }
    }
    Connections { target: QuickState; function onOpenChanged() { if (QuickState.open) root.refresh(); } }

    // Unmount everything on it, then switch it off. It fails, and says so, while a program still uses a file there.
    function eject(drive) {
        if (work.running) return;
        work.drive = drive; leaving = drive.path;
        work.command = ["sh", "-c", 'd=$1; shift; for p; do udisksctl unmount --no-user-interaction -b "$p" || exit 1; done; udisksctl power-off --no-user-interaction -b "$d" || udisksctl eject --no-user-interaction -b "$d" || [ $# -gt 0 ]', "sh", drive.path, ...drive.parts];
        work.running = true;
    }
    Process {
        id: work
        property var drive: null
        stderr: StdioCollector { id: trouble }
        onExited: code => {
            if (code === 0) { Toasts.show("eject", drive.name + " can be taken out"); Sounds.play("safe"); }
            else { root.leaving = ""; Toasts.show("eject", drive.name + " is still in use", /busy/i.test(trouble.text) ? "Close the files and windows that use it, then try again." : trouble.text.trim().split("\n").pop(), "warning"); }
            root.refresh();
        }
    }
    Process {
        id: scan
        command: ["lsblk", "--json", "--tree", "-o", "PATH,LABEL,MODEL,SIZE,TYPE,RM,HOTPLUG,MOUNTPOINTS,FSTYPE,FSAVAIL,FSUSE%"]
        stdout: StdioCollector { onStreamFinished: root.found(Read.drives(text || "{}")) }
    }
}
