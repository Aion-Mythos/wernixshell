// The snap panel: open or not, for which window, and whether it shows the layouts ("pick") or offers other windows for the
// zones that are left ("fill").
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../utils/Snap.js" as Logic

Singleton {
    id: root
    property bool open: false
    property string stage: "pick"
    property var client: null                    // the window, as in `hyprctl clients`
    property var monitor: null                   // its monitor, as in `hyprctl monitors`
    property var layouts: []                     // what the picker shows
    property var free: []                        // "fill": the zones still to fill, the first one now
    property var offered: []                     // "fill": addresses

    function toggle() { if (open) open = false; else Snapping.look(show); }
    function show() {
        client = Snapping.active;
        if (!client) { Toasts.show("info", "No window to place", "Click a window first."); return; }
        monitor = Snapping.monitorOf(client);
        layouts = Logic.layouts(Logic.area(monitor), Snapping.style);
        stage = "pick";
        SwitcherState.closeOthers();
        SwitcherState.open = false;
        open = true;
    }

    function choose(layout, zone) {
        if (Snapping.toggle(client, zone, monitor)) offer(layout, zone); else open = false;
    }
    function back() { Snapping.back(client); open = false; }

    // The other windows of the workspace for the zones beside `zone`; closes when there is nothing to offer.
    function offer(layout, zone) {
        const rect = z => Snapping.rect(z, monitor), workspace = client.workspace.name;
        const here = Snapping.clients.filter(c => c.workspace.name === workspace && c.address !== client.address);
        free = Logic.remaining(layout.zones, zone, rect, here);
        const good = Logic.candidates(Snapping.clients, workspace, [client.address], layout.zones.map(rect));
        offered = OpenWindows.all.map(w => w.address).filter(a => good.includes("0x" + a.replace(/^0x/, "")));
        stage = "fill";
        open = free.length > 0 && offered.length > 0;
    }
    // After a drag: `placed` is the window that was let go in a zone.
    function offerBeside(placed, zone, on) {
        client = placed; monitor = on;
        const layout = Logic.layoutOf(zone, Logic.area(on), Snapping.style);
        if (!layout || layout.zones.length < 2) return;
        SwitcherState.closeOthers();
        SwitcherState.open = false;
        offer(layout, zone);
    }
    function fill(address) {
        const other = Snapping.find("0x" + address.replace(/^0x/, ""));
        if (other) Snapping.snap(other, free[0], monitor);
        offered = offered.filter(a => a !== address);
        free = free.slice(1);
        if (free.length === 0 || offered.length === 0) open = false;
    }
    Connections {
        target: Hyprland
        enabled: root.open
        function onRawEvent(event) {
            const [name, on] = event.data.split(","), mine = root.client?.workspace.name ?? "";
            if (event.name === "workspacev2" && event.data.slice(event.data.indexOf(",") + 1) !== mine) root.open = false;      // the window is out of sight
            if (event.name === "activespecial" && on === root.monitor?.name && name !== mine && (name !== "" || mine.startsWith("special:"))) root.open = false;
            if (event.name !== "closewindow") return;
            if (root.client?.address === "0x" + event.data && root.stage === "pick") root.open = false;
            root.offered = root.offered.filter(a => a.replace(/^0x/, "") !== event.data);
            if (root.stage === "fill" && root.offered.length === 0) root.open = false;
        }
    }
    Connections {
        target: Quickshell
        function onScreensChanged() { if (!Quickshell.screens.some(s => s.name === root.monitor?.name)) root.open = false; }
    }
    // One panel at a time.
    Connections {
        target: SwitcherState
        function onOpenChanged() { if (SwitcherState.open) root.open = false; }
        function onPanelOpenChanged() { if (SwitcherState.panelOpen) root.open = false; }
    }
}
