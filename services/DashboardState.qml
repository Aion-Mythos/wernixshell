// Whether the dashboard is open, and which tab. It opens when the cursor rests on the bar's clock, and
// closes again when the cursor leaves it. Opened any other way (a click on the clock, a keybind, the IPC call) it stays
// open until you click outside it or press Escape.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property bool open: false
    property int tab: 0                // 0 Dash, 1 Media, 2 Performance, 3 Weather
    property bool picking: false          // the profile-picture chooser is open
    property string cropFile: ""          // for tests: start the crop step on this picture
    signal cropSave()                     // for tests: same as pressing "Use picture"
    property int faceVersion: 0           // goes up when the picture changes, so images reload
    property var clocks: ({})             // screen name -> the clock in that screen's bar, which the panel grows out of
    property string grownOn: ""           // the screen showing the panel; its bar clock hides meanwhile
    property real closedAt: 0
    onOpenChanged: if (!open) closedAt = Date.now()
    property bool hoverOpened: false
    property bool overZone: false
    property bool overPanel: false
    property bool enteredPanel: false     // the cursor has been inside the panel since it opened

    function toggle() { hoverOpened = false; open = !open; }
    function show(tabIndex) { if (tabIndex !== undefined) tab = tabIndex; hoverOpened = false; open = true; }

    function zoneHover(over) {
        // The panel shrinks back to the clock, often right under the cursor: that must not open it again.
        if (over && Date.now() - closedAt < 700) return;
        overZone = over;
        if (over) { closeTimer.stop(); if (!open) openTimer.restart(); }
        else { openTimer.stop(); closeTimer.restart(); }
    }
    function panelHover(over) { overPanel = over; if (over) { enteredPanel = true; closeTimer.stop(); } else closeTimer.restart(); }

    Timer { id: openTimer; interval: 180; onTriggered: if (root.overZone && !root.open) { root.hoverOpened = true; root.enteredPanel = false; root.open = true; } }
    // A stationary cursor may not report entering a panel that slides up under it, so give it a longer grace the first time.
    Timer { id: closeTimer; interval: root.enteredPanel ? 450 : 1800; onTriggered: if (root.hoverOpened && !root.overZone && !root.overPanel) root.open = false }
}
