// Installed apps (from .desktop files), plus what the launcher remembers about them: how often and how recently you
// launched each one (saved to ~/.local/state/wernixshell/launch-counts.json), your favourites and hidden apps (saved
// in shell.json under launcher.favourites / launcher.hidden).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../utils/LaunchRank.js" as Rank
import "../utils/QuickSources.js" as Sources

Singleton {
    id: apps
    property var counts: ({})   // { desktopEntryId: timesLaunched }
    property var recent: []     // ids of the last launched apps, newest first
    // DesktopEntries.applications is a live model (it follows apps being installed or removed); .values is a plain
    // array. Quickshell already drops NoDisplay, Hidden and non-Application entries, but it ignores OnlyShowIn and
    // NotShowIn, so those are applied here using `hiddenIds` (filled by the scan below).
    property var hiddenIds: ({})          // { desktopEntryId: true } for entries that belong to another desktop
    readonly property var visibleEntries: DesktopEntries.applications.values.filter(e => !e.noDisplay && !hiddenIds[e.id])
    // What the launcher offers: the visible apps minus the ones you hid yourself.
    readonly property var entries: visibleEntries.filter(e => !Settings.launcher.hidden.includes(e.id))
    readonly property var hiddenByUser: visibleEntries.filter(e => Settings.launcher.hidden.includes(e.id))

    // The dock's pins; until they are saved, the apps you use most.
    readonly property var dockPins: Settings.dock.pins ?? Rank.home(entries, Settings.launcher.favourites, counts, 6).map(e => e.id)
    function byId(id) { return visibleEntries.find(e => e.id === id) ?? null; }
    function isFavourite(id) { return Settings.launcher.favourites.includes(id); }
    function toggleFavourite(id) {
        const favs = Settings.launcher.favourites.filter(f => f !== id);
        if (favs.length === Settings.launcher.favourites.length) favs.push(id);   // it wasn't a favourite: add it
        Settings.set("launcher", "favourites", favs);
    }
    function hide(id) { Settings.set("launcher", "hidden", [...Settings.launcher.hidden, id]); }
    function unhideAll() { Settings.set("launcher", "hidden", []); }

    // Reveal an app's .desktop file: find it in the app folders, then open the folder with the default file manager.
    function openLocation(id) {
        // An id like "sub-app" can come from sub/app.desktop, so also try each "-" as a "/".
        const names = [id];
        for (let i = id.indexOf("-"); i >= 0; i = id.indexOf("-", i + 1)) names.push(id.slice(0, i) + "/" + id.slice(i + 1));
        locate.command = ["sh", "-c", 'for d in "$@"; do for n in $NAMES; do f="$d/$n.desktop"; [ -f "$f" ] && { dirname "$f"; exit 0; }; done; done; exit 1',
                          "sh", ...appDirs()];
        locate.environment = { NAMES: names.join(" ") };
        locate.running = true;
    }
    Process {
        id: locate
        stdout: StdioCollector { onStreamFinished: if (text.trim() !== "") Quickshell.execDetached(["xdg-open", text.trim()]) }
    }

    // The folders Quickshell reads, in priority order: $XDG_DATA_HOME, then each of $XDG_DATA_DIRS, plus /applications.
    function appDirs() {
        const dataHome = Quickshell.env("XDG_DATA_HOME") || Paths.home + "/.local/share";
        const dataDirs = (Quickshell.env("XDG_DATA_DIRS") || "/usr/local/share:/usr/share").split(":");
        return [dataHome, ...dataDirs].filter(d => d !== "").map(d => d.replace(/\/$/, "") + "/applications");
    }

    // Find desktop files that name the desktops they belong to / don't belong to, then work out which are not ours.
    function scanVisibility() {
        scan.command = ["grep", "-RHsE", "^(OnlyShowIn|NotShowIn)=", ...appDirs()];   // -R follows symlinks (Flatpak exports)
        scan.running = true;
    }
    function applyScan(output) {
        const mine = (Quickshell.env("XDG_CURRENT_DESKTOP") || "").split(":").filter(d => d !== "");
        const dirs = appDirs();
        const hidden = {};
        // shortcut: if the same id exists in two folders, the first folder should win; here a rule in either hides it.
        for (const line of output.split("\n")) {
            const m = line.match(/^(.*\.desktop):(OnlyShowIn|NotShowIn)=(.*)$/);
            if (!m) continue;
            const dir = dirs.find(d => m[1].startsWith(d + "/"));
            if (!dir) continue;
            const id = m[1].slice(dir.length + 1).replace(/\//g, "-").replace(/\.desktop$/, "");
            const listed = m[3].split(";").filter(d => d !== "");
            const overlap = listed.some(d => mine.includes(d));
            if ((m[2] === "OnlyShowIn" && !overlap) || (m[2] === "NotShowIn" && overlap)) hidden[id] = true;
        }
        hiddenIds = hidden;
    }
    Process {
        id: scan
        stdout: StdioCollector { onStreamFinished: apps.applyScan(text) }
    }
    // Re-scan shortly after the list of apps changes (several files can change at once).
    Timer { id: rescan; interval: 500; onTriggered: apps.scanVisibility() }
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { rescan.restart(); }
    }

    // Flatpak apps only appear if their export folders are in XDG_DATA_DIRS (they are on most systems, via /etc/profile.d).
    Process {
        id: flatpakCheck
        command: ["sh", "-c", "for d in /var/lib/flatpak/exports/share ~/.local/share/flatpak/exports/share; do [ -d $d/applications ] && echo $d; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const known = apps.appDirs();
                for (const d of text.split("\n").filter(x => x !== ""))
                    if (!known.includes(d + "/applications"))
                        console.warn("Flatpak apps in " + d + " are not shown: add it to XDG_DATA_DIRS");
            }
        }
    }

    // Open an app, or one of the actions from its desktop entry ("New private window"), and remember that you did.
    function launch(entry, action) {
        counts[entry.id] = (counts[entry.id] ?? 0) + 1;
        counts = counts;                                  // reassign so bindings notice the change
        recent = [entry.id, ...recent.filter(r => r !== entry.id)].slice(0, 16);
        file.setText(JSON.stringify({ counts: counts, recent: recent }));
        start(entry, "", action);
    }
    // Start an app, with a file if you give one. Quickshell's own execute() ignores Terminal=true, so those apps would run unseen.
    function start(entry, file, action) {
        const command = action ? action.command : entry.command;
        const cmd = file ? [...command, file] : command;
        Quickshell.execDetached({ command: entry.runInTerminal ? Sources.terminalApp(Settings.quick.terminal, cmd) : cmd, workingDirectory: entry.workingDirectory });
    }

    Component.onCompleted: {
        // Quickshell can only watch folders that exist when it starts, so make sure the user's one does.
        Quickshell.execDetached(["mkdir", "-p", Paths.state, appDirs()[0]]);
        scanVisibility();
        flatpakCheck.running = true;
    }

    // For scripts and debugging: one line per desktop entry the shell can see, hidden ones included.
    //   qs -c wernixshell ipc call apps list      ->  id|noDisplay|otherDesktop|name   (the launcher shows the ones with false|false)
    IpcHandler {
        target: "apps"
        function list(): string {
            return DesktopEntries.applications.values.map(e => e.id + "|" + e.noDisplay + "|" + (hiddenIds[e.id] === true) + "|" + e.name).join("\n");
        }
    }

    FileView {
        id: file
        path: Paths.state + "/launch-counts.json"
        printErrors: false   // a missing file on first run is normal
        onLoaded: {
            try {
                const saved = JSON.parse(text());
                // Older versions saved just the counts; newer ones save { counts, recent }.
                apps.counts = saved.counts ?? saved;
                apps.recent = saved.recent ?? [];
            } catch (e) { console.warn("launch-counts.json is not readable, starting fresh:", e); }
        }
        // First run: no file yet, that's fine, counts stay empty.
    }
}
