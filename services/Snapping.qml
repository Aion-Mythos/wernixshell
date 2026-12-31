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
        before = Object.assign({}, before, { [client.address]: Logic.remember(before[client.address], was ?? client, place, monitorOf(was ?? client) ?? monitor) });
        Hyprland.dispatch(command);
        settle.restart();
        // What comes next (the other zones) counts with the new place, before Hyprland is asked again.
        clients = clients.map(c => c.address !== client.address ? c : Object.assign({}, c, { floating: true, fullscreen: 0, monitor: monitor.id, workspace: client.monitor === monitor.id ? c.workspace : monitor.activeWorkspace,
                                                                                            at: [place.x, place.y], size: [place.width, place.height] }));
    }
    function back(client) {
        const kept = before[client.address], here = monitorOf(client);
        const command = Logic.backCommand(client, kept && !kept.tiled && here ? Logic.origin(kept, monitors, here, style) : null);
        if (command !== "") { Hyprland.dispatch(command); forget(client.address); }
    }
    // Choosing the zone it is in already takes it out of there. False when it did.
    function toggle(client, zone, monitor) {
        const out = client.floating && !!before[client.address] && Logic.inZone(before[client.address], rect(zone, monitor), client);
        if (out) back(client); else snap(client, zone, monitor);
        return !out;
    }
    // Some programs do not get as small as their zone. The size they took instead is kept, so that they still count as in it.
    Timer {
        id: settle
        interval: 250
        onTriggered: HyprAsk.ask(["j/clients"], ([now]) => {
            const next = Object.assign({}, root.before);
            for (const c of now ?? []) {
                const kept = next[c.address];
                if (kept && !kept.reached && c.floating && c.at[0] === kept.zone.x && c.at[1] === kept.zone.y)
                    next[c.address] = Object.assign({}, kept, { reached: { x: c.at[0], y: c.at[1], width: c.size[0], height: c.size[1] } });
            }
            root.before = next;
        })
    }
    function forget(address) { const rest = Object.assign({}, before); delete rest[address]; before = rest; }

    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "closewindow" && root.before["0x" + event.data]) root.forget("0x" + event.data); }
    }
}
