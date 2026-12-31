// How many notifications came since the list of them (the control panel, or the flyout) was last open. Kept over a reload of the shell.
// shortcut: after a restart of the shell the old ones count as read; save `seen` in services/Notifs if that matters.
pragma Singleton
import QtQuick
import Quickshell
import qs.services

Singleton {
    id: root
    readonly property var list: Notifs.listOpen ? [] : Notifs.history.filter(r => r.time > kept.seen)       // the app badges (modules/dock/AppBadges) count these too
    readonly property int count: list.length
    PersistentProperties { id: kept; reloadableId: "unread"; property real seen: Date.now() }
    Connections { target: Notifs; function onListOpenChanged() { kept.seen = Date.now(); } }
}
