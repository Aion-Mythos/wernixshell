pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.config

// Notification server + state. Each notification becomes a "record":
//   { id, appName, appIcon, summary, body, image, urgency, time, n }
// `n` is the live Notification object (has actions, can be dismissed) and is null for records
// restored from disk after a restart. History is saved to ~/.local/state/wernixshell/notif-history.json.
Singleton {
    id: root

    property var history: []        // all records, newest first (max 50)
    property var popups: []         // records currently shown as popups
    property bool dnd: false        // Do Not Disturb: no popups, history still fills
    property bool panelOpen: false  // the history panel
    property int nextId: 1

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

    // How long a popup stays: critical = until dismissed; else the app's timeout (seconds), else 5s.
    function timeoutMs(rec) {
        if (rec.urgency === NotificationUrgency.Critical) return 0;   // 0 = never expires
        const t = rec.n?.expireTimeout ?? -1;
        return t === 0 ? 0 : t > 0 ? t * 1000 : Settings.notifications.timeout * 1000;
    }

    NotificationServer {
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true;                       // keep it alive so we can show/act on it
            const rec = {
                id: root.nextId++, appName: n.appName, appIcon: n.appIcon, summary: n.summary,
                body: n.body, image: n.image, urgency: n.urgency, time: Date.now(), n: n
            };
            // When the app closes it (or we dismiss it) the live object goes away.
            n.closed.connect(() => { rec.n = null; root.hidePopup(rec); });
            root.history = [rec, ...root.history].slice(0, 50);
            if (!root.dnd) root.popups = [rec, ...root.popups];
            root.persist();
        }
    }

    FileView {
        id: file
        path: Paths.state + "/notif-history.json"
        printErrors: false
        onLoaded: {
            root.history = JSON.parse(text());
            root.nextId = root.history.reduce((m, r) => Math.max(m, r.id), 0) + 1;
        }
    }

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Paths.state])

    // qs -c wernixshell ipc call notifs toggleDnd
    IpcHandler {
        target: "notifs"
        function toggleDnd(): void { root.dnd = !root.dnd; }
        function togglePanel(): void { root.panelOpen = !root.panelOpen; }
        function clear(): void { root.clearAll(); }
    }
}
