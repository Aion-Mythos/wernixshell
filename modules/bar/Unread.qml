// How many notifications came since the list of them (the control panel, or the flyout) was last open. Kept over a reload of the shell.
// shortcut: after a restart of the shell the old ones count as read; save `seen` in services/Notifs if that matters.
pragma Singleton
import QtQuick
import Quickshell
import qs.services

Singleton {
    id: root
    readonly property int count: Notifs.listOpen ? 0 : Notifs.history.filter(r => r.time > kept.seen).length
    PersistentProperties { id: kept; reloadableId: "unread"; property real seen: Date.now() }
    Connections { target: Notifs; function onListOpenChanged() { kept.seen = Date.now(); } }
}
