pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.config
import "../utils/NotifGroups.js" as Groups

// Notification server + state. Each notification becomes a "record":
//   { id, appName, appIcon, desktopEntry, summary, body, image, urgency, time, n }
// `n` is the live Notification object (has actions, can be dismissed) and is null for records
// restored from disk after a restart. History is saved to ~/.local/state/wernixshell/notif-history.json.
Singleton {
    id: root

    property var history: []        // all records, newest first (max 50)
    property var popups: []         // records currently shown as popups
    property bool dnd: false        // Do Not Disturb: no popups, history still fills
    property bool panelOpen: false  // quick settings (modules/notifications/Center.qml, or the flyout of Beginner Friendly)
    property bool drawerOpen: false // the notifications in Ricer's Dream (modules/notifications/NotifDrawer.qml)
    function toggleList() { if (listOpen) closeList(); else openList(); }
    function closePanels() { panelOpen = false; drawerOpen = false; }
    property int nextId: 1
    property Item replyCard: null   // the card you are writing a reply on; its window then takes the keyboard

    // In the list: one heading per app, and its older messages only after a click on it.
    property var openedApps: []
    readonly property var grouped: Groups.group(history, openedApps)
    function toggleApp(name) { openedApps = openedApps.includes(name) ? openedApps.filter(a => a !== name) : [...openedApps, name]; }
    // Where every notification is listed: the drawer of the bell, or in Beginner Friendly the flyout over the clock.
    readonly property bool listOpen: Theme.beginner ? BeginnerState.notificationsOpen : drawerOpen
    function openList() { if (Theme.beginner) BeginnerState.notificationsOpen = true; else drawerOpen = true; }
    function closeList() { if (Theme.beginner) BeginnerState.notificationsOpen = false; else drawerOpen = false; }
    onListOpenChanged: { openedApps = []; replyCard = null; if (listOpen) popups = []; }      // it lists them all
    onPanelOpenChanged: if (panelOpen) PopoutState.close()
    onDrawerOpenChanged: if (drawerOpen) PopoutState.close()
    function dismissApp(name) {
        const own = history.filter(r => r.appName === name);
        history = history.filter(r => r.appName !== name);
        popups = popups.filter(r => r.appName !== name);
        own.forEach(r => r.n?.dismiss());
        persist();
    }

    // The popups that are on screen: the newest three, and always the one you are writing a reply on. The others wait.
    readonly property var shownPopups: Groups.shown(popups, 3, replyCard?.popup ? replyCard.rec.id : -1)

    // How long ago it came: "5 min". Follows the clock.
    function since(rec) { return Groups.since(rec.time, clock.date.getTime()); }
    SystemClock { id: clock; precision: SystemClock.Minutes }

    function persist() {
        // JSON can't hold the live object, so skip `n`.
        file.setText(JSON.stringify(history, (k, v) => k === "n" ? undefined : v));
    }

    function hidePopup(rec) { popups = popups.filter(r => r !== rec); }

    // Remove from popups + history and tell the app it was dismissed.
    function dismiss(rec) {
        rec.n?.dismiss();
        hidePopup(rec);
        history = history.filter(r => r !== rec);
        persist();
    }

    function clearAll() {
        history.forEach(r => r.n?.dismiss());
        popups = [];
        history = [];
        persist();
    }

    function timeoutMs(rec) { return Groups.timeout(rec.n?.expireTimeout ?? -1, rec.urgency === NotificationUrgency.Critical, Settings.notifications.timeout); }

    NotificationServer {
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        inlineReplySupported: true

        onNotification: n => {
            n.tracked = true;                       // keep it alive so we can show/act on it
            // After a reload the open ones come again: go on with the record they already have.
            const old = n.lastGeneration ? root.history.find(r => !r.n && r.appName === n.appName && r.summary === n.summary && r.body === n.body) : undefined;
            const rec = {
                id: old?.id ?? root.nextId++, appName: n.appName, appIcon: n.appIcon, desktopEntry: n.desktopEntry, summary: n.summary,
                body: n.body, image: n.image, urgency: n.urgency, time: old?.time ?? Date.now(), n: n
            };
            // When the app closes it (or we dismiss it) the live object goes away.
            n.closed.connect(() => { rec.n = null; root.hidePopup(rec); });
            root.history = old ? root.history.map(r => r === old ? rec : r) : [rec, ...root.history].slice(0, 50);
            if (!old && !root.dnd && !n.hints["suppress-sound"]) Sounds.play(n.urgency === NotificationUrgency.Critical ? "urgent" : "message");
            // A critical battery warning can end in a suspend, so Do Not Disturb does not hide it.
            const quiet = root.dnd && !(n.desktopEntry === "pbd-agent" && n.urgency === NotificationUrgency.Critical);
            if (!quiet && !root.listOpen) root.popups = [rec, ...root.popups];
            root.persist();
        }
    }

    FileView {
        id: file
        path: Paths.state + "/notif-history.json"
        printErrors: false
        onLoaded: {
            try {
                const saved = JSON.parse(text());
                root.nextId = saved.reduce((m, r) => Math.max(m, r.id), 0) + 1;
                root.history = saved;
            } catch (e) { console.warn("notif-history.json is not readable, starting fresh:", e); }
        }
    }

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Paths.state])

    // qs -c wernixshell ipc call notifs toggleDnd
    IpcHandler {
        target: "notifs"
        function toggleDnd(): void { root.dnd = !root.dnd; }
        function togglePanel(): void { root.panelOpen = !root.panelOpen; }
        function toggleList(): void { root.toggleList(); }
        function clear(): void { root.clearAll(); }
    }
}
