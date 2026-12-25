// Which bar popout is open ("battery", "media", "timers", "drives" or "" for none) and where it hangs. The control panel
// (Notifs.panelOpen) is not one of them, but toggle("quick") opens it, and only one of the two is open at a time.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services

Singleton {
    id: root
    property string current: ""
    property real anchorY: 0              // y of the clicked item's centre (used when the bar is vertical)
    property real anchorX: 0              // x of the clicked bar item's centre, in screen coordinates
    property string screenName: ""        // the monitor whose bar was clicked (the focused one)
    property bool hoverOpened: false      // opened by hovering: it closes again when the pointer leaves

    // A bar item calls this when clicked: opens its popout, or closes it if it is already open.
    function toggle(name, item) {
        if (name === "quick") { Notifs.panelOpen = !Notifs.panelOpen; return; }
        Notifs.panelOpen = false;
        if (current === name) { close(); return; }
        hoverOpened = false;
        const pt = item.mapToItem(null, item.width / 2, item.height / 2);
        anchorX = pt.x; anchorY = pt.y;
        screenName = Hyprland.focusedMonitor?.name ?? "";
        current = name;
    }

    // Hover popups: open when the pointer is over a bar widget, close shortly after it leaves both the widget and the card.
    property bool overCard: false
    property bool overAnchor: false
    function hoverEnter(name, item) {
        overAnchor = true; closeTimer.stop();
        if (current === name) return;
        const pt = item.mapToItem(null, item.width / 2, item.height / 2);
        anchorX = pt.x; anchorY = pt.y;
        screenName = Hyprland.focusedMonitor?.name ?? "";
        hoverOpened = true; current = name;
    }
    // Opens by itself, for something that just happened, and goes away again unless the pointer comes to it.
    function peek(name, item) { hoverEnter(name, item); overAnchor = false; closeTimer.stop(); peekTimer.restart(); }
    Timer { id: peekTimer; interval: 6000; onTriggered: if (root.hoverOpened && !root.overCard && !root.overAnchor) root.close() }
    function hoverLeave() { overAnchor = false; closeTimer.restart(); }
    function cardHover(over) { overCard = over; if (over) closeTimer.stop(); else closeTimer.restart(); }
    Timer { id: closeTimer; interval: 260; onTriggered: if (root.hoverOpened && !root.overCard && !root.overAnchor) root.close() }
    function close() { current = ""; }

    // Open a page of the Settings window (by its file name, e.g. "Audio") and close the popout or the control panel.
    function openSettings(file) {
        SettingsState.page = SettingsIndex.pageIndex(file);
        SettingsState.open = true;
        close();
        Notifs.panelOpen = false;
    }
}
