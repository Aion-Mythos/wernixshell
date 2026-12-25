// How long each app was in front today, for the Work tab. Off until you turn it on in Settings > Timers & work. Only app
// names and seconds are kept, in ~/.local/state/wernixshell/usage.json on this computer. It stops after two minutes
// without a touch, but not while a video plays.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.config
import qs.services
import "../utils/Usage.js" as Sum

Singleton {
    id: root
    property bool ready: false               // the file was read (or there is none yet), so saving cannot lose anything
    property var days: ({})
    readonly property var today: Sum.list(days[Qt.formatDate(clock.date, "yyyy-MM-dd")])
    readonly property real total: today.reduce((s, a) => s + a.seconds, 0)
    function words(seconds) { return Sum.words(seconds); }

    readonly property var window: Hyprland.activeToplevel
    readonly property bool seen: !!(window?.workspace?.active || window?.workspace?.name?.startsWith("special"))
    // Hyprland names no active window until the focus first moves; Wayland does.
    readonly property string app: !Settings.work.usage || idle.isIdle ? "" : !window ? ToplevelManager.activeToplevel?.appId ?? ""
                                  : seen ? window.wayland?.appId || window.lastIpcObject?.class || "" : ""
    property string current: ""              // the app being counted, since `since`
    property real since: Date.now()
    onAppChanged: {
        // The two minutes before it went idle do not count, and up to two of them are written down already.
        count(idle.isIdle ? Date.now() - idle.timeout * 1000 : Date.now());
        current = app;
        since = Date.now();
    }

    function count(until) {
        const seconds = (until - since) / 1000;
        since = Date.now();
        if (current === "" || seconds > 180) return;           // no tick for that long: the computer was asleep
        days = Sum.add(days, Qt.formatDate(new Date(), "yyyy-MM-dd"), current, seconds);
        if (ready) file.setText(JSON.stringify(days));
    }
    SystemClock { id: clock; precision: SystemClock.Minutes; onDateChanged: root.count(Date.now()) }
    IdleMonitor { id: idle; enabled: Settings.work.usage; timeout: 120 }

    FileView {
        id: file
        path: Paths.state + "/usage.json"
        printErrors: false
        onLoaded: {
            try { root.days = JSON.parse(text()); root.ready = true; }
            catch (e) { console.warn("usage.json is not valid JSON; the time per app is not saved until it is fixed or removed:", e); }
        }
        onLoadFailed: error => root.ready = error === FileViewError.FileNotFound
    }
}
