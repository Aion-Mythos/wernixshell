// Events from the .ics files in ~/.config/wernixshell/calendars, for the Today view. The files are only read, never
// changed, and read again when they change. Reminds you 10 minutes before an event that has a time.
pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "../utils/Agenda.js" as Agenda

Singleton {
    id: root
    readonly property string folder: Paths.config + "/calendars"
    property var byFile: ({})                // path to its items, see ics() in utils/Agenda.js
    readonly property int day: Agenda.numOf(clock.date)
    // The events of the days from..to (day numbers, to not included).
    function between(from, to) { return Agenda.expand([].concat(...Object.values(byFile)), from, to).map(e => Object.assign(e, { id: e.id + "@" + e.day })); }
    readonly property var week: between(day, day + 7)
    // The next four in the coming week, without the ones that are over.
    readonly property var upcoming: week.filter(e => e.end > clock.date.getTime() || e.start >= clock.date.getTime()).sort((a, b) => a.start - b.start || (a.id < b.id ? -1 : 1)).slice(0, 4)
    property real reminded: Date.now()

    function when(e, shown) {                // shown: a day whose name is left out
        const start = new Date(e.start);
        return [Agenda.numOf(start) !== shown && Agenda.dayName(Agenda.numOf(start), day), e.time ? Qt.formatTime(start, Settings.timeFormat) : shown === undefined || Agenda.numOf(start) !== shown ? "all day" : "All day", e.file].filter(x => x).join(", ");
    }
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        onDateChanged: {
            const from = Math.max(root.reminded, Date.now() - 600000), now = Date.now();       // nothing stale after a sleep
            root.reminded = now;
            for (const e of root.week)
                if (e.time && e.start - 600000 > from && e.start - 600000 <= now) Planner.remind(e.title, root.when(e));
        }
    }

    Process { running: true; command: ["mkdir", "-p", root.folder]; onExited: files.folder = Paths.url(root.folder) }
    Instantiator {
        model: FolderListModel { id: files; nameFilters: ["*.ics"]; showDirs: false }
        FileView {
            id: calendar
            required property string filePath
            required property string fileBaseName
            path: filePath.startsWith(root.folder) ? filePath : ""         // until its folder is set, the list shows another one
            watchChanges: true
            onFileChanged: reload()
            onLoaded: {
                try { root.byFile = Object.assign({}, root.byFile, { [filePath]: Agenda.ics(text(), fileBaseName) }); }
                catch (e) { console.warn("could not read the calendar", filePath, e); }
            }
            Component.onDestruction: { const rest = Object.assign({}, root.byFile); delete rest[filePath]; root.byFile = rest; }
        }
    }
}
