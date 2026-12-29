// What the dock and the taskbar share: the pinned and running apps, and what a click does.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services
import "../utils/Dock.js" as Logic

Singleton {
    readonly property var windows: LauncherSearch.windows.map(w => ({ appId: w.appId || w.cls, address: w.address }))
    readonly property string active: Hyprland.activeToplevel?.address ?? ""

    function items(pins, showRunning) { return Logic.shown(Logic.items(pins, windows), showRunning, id => Apps.byId(id)); }
    function open(item) {
        if (!item.windows.length) { Apps.launch(Apps.byId(item.id)); return; }
        Hyprland.dispatch(`hl.dsp.focus({ window = "${LauncherSearch.address({ address: Logic.next(item.windows, active) })}" })`);
    }
    // The pins after pinning or unpinning `id`; unchanged for something that is not an installed app.
    function toggled(pins, id) { return Apps.byId(id) ? Logic.toggle(pins, id) : pins; }
}
