// Puts windows in snap zones and back. The picker, the dragging and `ipc call snap` (modules/snap) all go through here. A
// snapped window floats at the exact place of its zone; what it was before is remembered until it closes.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../utils/Snap.js" as Logic

Singleton {
    id: root
    // As Hyprland said it at the last look().
    property var clients: []
    property var monitors: []
    property var active: null                    // the window you are on, null when it is not in sight
    property var style: ({ inner: Logic.gaps(0), outer: Logic.gaps(0), border: 0 })
    property var before: ({})                    // address -> Logic.remember()

    function look(done) {
        HyprAsk.ask(["j/clients", "j/monitors", "j/activewindow", "j/getoption general:gaps_in", "j/getoption general:gaps_out", "j/getoption general:border_size"], a => {
            clients = a[0] ?? []; monitors = a[1] ?? [];
            style = { inner: Logic.gaps(a[3]?.css ?? a[3]?.custom), outer: Logic.gaps(a[4]?.css ?? a[4]?.custom), border: Math.max(0, a[5]?.int ?? 0) };
            const client = find(a[2]?.address), monitor = client ? monitorOf(client) : null;
            // Hyprland can keep the last window as the active one on a workspace without it.
            active = monitor && [monitor.activeWorkspace?.name, monitor.specialWorkspace?.name].includes(client.workspace.name) ? client : null;
            done();
        });
    }
    function find(address) { return clients.find(c => c.address === address) ?? null; }
    function monitorOf(client) { return monitors.find(m => m.id === client.monitor) ?? null; }
    function rect(zone, monitor) { return Logic.place(zone, Logic.area(monitor), style); }

    // `was` is the window as it was before a drag, when that differs from `client`.
    function snap(client, zone, monitor, was) {
        const place = rect(zone, monitor), command = Logic.snapCommand(client, place, client.monitor === monitor.id ? "" : monitor.name);
        if (command === "") return;
        before = Object.assign({}, before, { [client.address]: Logic.remember(before[client.address], was ?? client, place) });
        Hyprland.dispatch(command);
        // What comes next (the other zones) counts with the new place, before Hyprland is asked again.
        clients = clients.map(c => c.address !== client.address ? c : Object.assign({}, c, { floating: true, fullscreen: 0, monitor: monitor.id, workspace: client.monitor === monitor.id ? c.workspace : monitor.activeWorkspace,
                                                                                            at: [place.x, place.y], size: [place.width, place.height] }));
    }
    function back(client) {
        const command = Logic.backCommand(client, before[client.address]);
        if (command !== "") { Hyprland.dispatch(command); forget(client.address); }
    }
    // Choosing the zone it is in already takes it out of there. False when it did.
    function toggle(client, zone, monitor) {
        const out = client.floating && !!before[client.address] && Logic.same(rect(zone, monitor), client);
        if (out) back(client); else snap(client, zone, monitor);
        return !out;
    }
    function forget(address) { const rest = Object.assign({}, before); delete rest[address]; before = rest; }

    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "closewindow" && root.before["0x" + event.data]) root.forget("0x" + event.data); }
    }
}
