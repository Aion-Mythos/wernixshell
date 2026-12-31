// The unread count per app (by desktop entry id), for the icons of the dock, the taskbar and the launcher. It counts
// what the unread mark by the clock counts (modules/bar/Unread). Some apps (Telegram...) report a count of their own over
// D-Bus, in the way Unity's launcher had it; that one goes first. Nothing runs or is counted while the setting is off.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.modules.bar
import qs.services
import "../../utils/Badges.js" as Logic

Singleton {
    id: root
    property var said: ({})             // what the apps report themselves, see heard() in utils/Badges.js
    readonly property bool on: Settings.dock.badges
    readonly property var notes: on ? Unread.list : []
    readonly property var counts: notes.length || Object.keys(said).length ? Logic.counts(notes, apps, said) : ({})
    readonly property var apps: Logic.index(on ? Apps.visibleEntries : [])
    // Apps can report in bursts, and every new `said` counts everything again: at most ten times a second.
    property var latest: ({})
    function hear(next) { if (next === latest) return; latest = next; if (!batch.running) batch.start(); }
    Timer { id: batch; interval: 100; onTriggered: root.said = root.latest }

    // It sleeps until the bus has one of these two signals: a new count, or a program that left the bus.
    Process {
        id: bus
        property int tries: 0
        command: ["setpriv", "--pdeathsig", "TERM", "busctl", "--user", "--json=short",
                  "--match=type='signal',interface='com.canonical.Unity.LauncherEntry',member='Update'",
                  "--match=type='signal',sender='org.freedesktop.DBus',member='NameOwnerChanged',arg2=''", "monitor"]
        stdout: SplitParser { onRead: line => { bus.tries = 0; root.hear(Logic.heard(root.latest, line)); } }
        onRunningChanged: if (!running) { batch.stop(); root.latest = {}; root.said = {}; if (root.on && ++tries < 5) again.restart(); }     // without busctl it gives up
    }
    Timer { id: again; interval: 10000; onTriggered: bus.running = root.on }
    onOnChanged: { bus.tries = 0; bus.running = on; }
    Component.onCompleted: bus.running = on
}
