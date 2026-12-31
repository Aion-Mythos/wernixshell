// The open windows, the most recently used first, and what you can do with one. Shared by the window switcher and the
// previews of the taskbar and the dock. The order is kept here as the focus moves: Hyprland's own numbers
// (focusHistoryID) are only as fresh as the last time they were asked for.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../utils/Windows.js" as Logic

Singleton {
    id: root
    property var recent: []                      // addresses, the last focused one first
    readonly property var all: Logic.order(Hyprland.toplevels.values.filter(t => Logic.switchable(t.lastIpcObject)).map(t => (
        { address: t.address, history: t.lastIpcObject?.focusHistoryID ?? -1, toplevel: t })), recent)
    // The first one is the window you are on, unless you went to a workspace without it (Hyprland then keeps it as the active one).
    readonly property bool firstIsHere: {
        const name = all[0]?.toplevel.workspace?.name ?? "";
        return name.startsWith("special:") || (name !== "" && name === (Hyprland.focusedWorkspace?.name ?? name)) || !!all[0]?.toplevel.lastIpcObject?.pinned;
    }

    function touch(address) { recent = Logic.focused(recent, address); }
    Connections {
        target: Hyprland
        function onActiveToplevelChanged() { root.touch(Hyprland.activeToplevel?.address ?? ""); }
        function onRawEvent(event) { if (event.name === "closewindow") root.recent = root.recent.filter(a => a !== event.data); }
    }
    Component.onCompleted: touch(Hyprland.activeToplevel?.address ?? "")

    function selector(address) { return "address:" + (address.startsWith("0x") ? "" : "0x") + address; }
    function focus(address) { Hyprland.dispatch(`hl.dsp.focus({ window = "${selector(address)}" })`); }
    function close(address) { Hyprland.dispatch(`hl.dsp.window.close({ window = "${selector(address)}" })`); }
}
