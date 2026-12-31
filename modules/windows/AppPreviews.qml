// The previews over an app of the taskbar or the dock: a live picture of each of its open windows. Each bar has one of
// its own; its icons call enter() and leave(). It opens after a moment, at once when you go on to the next app, and
// closes shortly after the pointer has left both the icon and the panel. It never takes the keyboard, and takes no
// pictures while it is closed.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.config
import qs.services

PopupWindow {
    id: win
    required property var bar                    // the window with the icons
    property real room: 1000                     // how wide the panel may be; the strip it moves in is centred on the bar
    property real screenHeight: 1080
    property int gap: 0                          // between the bar and the panel; 0 joins them
    readonly property bool open: appId !== ""

    property string appId: ""                    // whose windows show
    property string wanted: ""                   // whose icon the pointer is on
    property real wantedX: 0                     // the middle of that icon, in the bar
    property real centre: 0

    readonly property var windows: OpenWindows.all.filter(w => idOf(w.address) === shownId)
    property string shownId: ""                  // stays while the panel fades away
    function idOf(address) { return DockApps.windows.find(w => w.address === address)?.appId ?? ""; }
    // In the order they were opened, so they do not swap places as you use them.
    readonly property var inOrder: { const all = Hyprland.toplevels.values.map(t => t.address); return windows.slice().sort((a, b) => all.indexOf(a.address) - all.indexOf(b.address)); }
    onWindowsChanged: if (open && windows.length === 0) dismiss()

    function enter(item, id) {
        if (!Settings.dock.previews) return;
        wanted = id;
        wantedX = item.mapToItem(null, item.width / 2, 0).x;
        closing.stop();
        if (open) show(); else opening.restart();
    }
    function leave(id) {
        if (wanted !== id) return;               // the pointer is on the next icon already
        wanted = "";
        opening.stop();
        if (open) closing.restart();
    }
    function show() {
        if (!DockApps.windows.some(w => w.appId === wanted)) { appId = ""; return; }       // pinned, but not running
        if (!open) Hyprland.refreshToplevels();  // for the sizes
        if (shownId !== wanted) zone.kept = 0;
        centre = wantedX; shownId = wanted; appId = wanted;
    }
    function dismiss() { opening.stop(); closing.stop(); wanted = ""; appId = ""; zone.kept = 0; }

    Timer { id: opening; interval: 400; onTriggered: if (SwitcherState.open || SwitcherState.otherOpen) restart(); else win.show() }
    Timer { id: closing; interval: 260; onTriggered: win.dismiss() }
    Connections {
        target: SwitcherState
        function onOpenChanged() { if (SwitcherState.open) win.dismiss(); }
        function onOtherOpenChanged() { if (SwitcherState.otherOpen) win.dismiss(); }
    }
    Connections { target: Settings.dock; function onPreviewsChanged() { win.dismiss(); } }

    visible: open || card.opacity > 0
    color: "transparent"
    implicitWidth: Math.max(1, room); implicitHeight: row.maxHeight + 36 + 8 + 2 * 12 + gap
    anchor { window: win.bar; rect { x: win.bar.width / 2; y: 0; width: 1; height: 1 } edges: Edges.Top; gravity: Edges.Top; adjustment: PopupAdjustment.None }
    mask: Region { item: zone }                  // the rest of the strip lets the pointer through

    Item {
        id: zone                                 // the panel and the gap under it, so the way from the icon has no hole
        property real kept: 0                    // closing a window makes the panel narrower: the pointer must not fall out of it
        width: Math.max(card.width, kept); height: card.height + win.gap
        x: Math.max(0, Math.min(win.width - width, win.centre - win.bar.width / 2 + win.width / 2 - width / 2))
        y: win.height - height
        HoverHandler { onHoveredChanged: if (hovered) closing.stop(); else { zone.kept = 0; if (win.open && win.wanted === "") closing.restart(); } }

        CutShape {
            id: card
            x: (zone.width - width) / 2
            width: row.width + 24; height: row.height + 24
            fill: Theme.panel
            topLeft: 20; topRight: 20; bottomLeft: win.gap > 0 ? 14 : 0; bottomRight: bottomLeft
            opacity: win.open ? 1 : 0
            Behavior on opacity { enabled: win.windows.length > 0; NumberAnimation { duration: Theme.dur(130); easing.type: Theme.ease } }
            Accessible.role: Accessible.List
            Accessible.name: (Apps.byId(win.shownId)?.name ?? win.shownId) + ", open windows"
            WindowRow {
                id: row
                x: 12; y: 12
                room: win.room - 24
                maxHeight: Math.round(Math.max(100, Math.min(190, win.screenHeight * 0.17)))
                minHeight: 90
                windows: win.visible ? win.inOrder : []
                live: win.open
                onChosen: address => { win.dismiss(); OpenWindows.focus(address); }
                onCloseAsked: address => { zone.kept = zone.width; OpenWindows.close(address); }
            }
        }
    }
}
