// The workspace overview: every workspace with live pictures of its windows. Click a window or a workspace to go there,
// drag a window to another workspace, middle click it to close it. Keys: the arrows and Enter, 1 to 9, Esc. Open it with
//   qs -c wernixshell ipc call overview toggle      or      hl.bind("SUPER + Tab", hl.dsp.global("wernixshell:overview"))
// or a right click on the workspaces in the bar.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.services
import "../../utils/Overview.js" as Layout

Scope {
    id: overview
    GlobalShortcut { appid: "wernixshell"; name: "overview"; description: "Open the workspace overview"; onPressed: OverviewState.toggle() }
    IpcHandler { target: "overview"; function toggle(): void { OverviewState.toggle(); } }

    // One popup at a time, as in the capture menu.
    readonly property bool otherOpen: LauncherState.open || QuickState.open || ClipboardState.open || SessionState.open || KeybindsState.open
                                      || DashboardState.open || TodayState.open || Capture.open || Notifs.panelOpen || Notifs.drawerOpen || BeginnerState.notificationsOpen || PopoutState.current !== "" || Wallpapers.pickerOpen
    onOtherOpenChanged: if (otherOpen) OverviewState.open = false

    // Where the windows are is asked for when the overview opens and after every change while it is open.
    function refresh() { Hyprland.refreshMonitors(); Hyprland.refreshWorkspaces(); Hyprland.refreshToplevels(); }
    Timer { id: soon; interval: 80; onTriggered: overview.refresh() }
    Connections {
        target: Hyprland
        enabled: OverviewState.open || overview.leaving.length > 0
        function onRawEvent(event) {
            if (event.name === "activewindow" && !OverviewState.open) overview.leave();
            else if (/window|workspace|fullscreen/.test(event.name)) soon.restart();
        }
    }

    // Giving the keyboard back makes Hyprland focus the last window again, and go to its workspace. So the overview closes
    // first, and the command goes out after that focus event, or after a moment when there is no window to focus.
    property var leaving: []
    function closeAnd(...commands) { leaving = commands; OverviewState.open = false; released.restart(); }
    function leave() { for (const command of leaving) Hyprland.dispatch(command); leaving = []; }
    Timer { id: released; interval: 120; onTriggered: overview.leave() }
    Connections {
        target: OverviewState
        function onOpenChanged() {
            if (!OverviewState.open) return;
            for (const other of [LauncherState, QuickState, ClipboardState, SessionState, KeybindsState, DashboardState, TodayState, Capture]) other.open = false;
            Notifs.closePanels();
            BeginnerState.closeAll();
            PopoutState.close();
            Wallpapers.pickerOpen = false;
            overview.refresh();
        }
    }

    function address(toplevel) { return "address:" + (toplevel.address.startsWith("0x") ? "" : "0x") + toplevel.address; }
    function goTo(ws) {
        if (ws.special) {                        // going to its last used window shows it, also when it shows already (toggling would hide it)
            const recent = t => t.lastIpcObject?.focusHistoryID ?? 0;
            const last = Hyprland.toplevels.values.filter(t => t.workspace?.name === ws.name).sort((a, b) => recent(a) - recent(b))[0];
            if (last) goToWindow(last); else OverviewState.open = false;
            return;
        }
        const special = Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.name ?? "";       // the one that shows now, over the others
        closeAnd(...(special !== "" ? [`hl.dsp.workspace.toggle_special(${JSON.stringify(special.slice("special:".length))})`] : []),
                 `hl.dsp.focus({ workspace = ${JSON.stringify(Layout.target(ws))} })`);
    }
    function goToWindow(toplevel) { closeAnd(`hl.dsp.focus({ window = "${address(toplevel)}" })`); }
    function close(toplevel) { Hyprland.dispatch(`hl.dsp.window.close({ window = "${address(toplevel)}" })`); }
    function toggleFloating(toplevel) { Hyprland.dispatch(`hl.dsp.window.float({ window = "${address(toplevel)}" })`); }
    function move(toplevel, ws) {
        if (toplevel.workspace?.name !== ws.name)
            Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${JSON.stringify(Layout.target(ws))}, follow = false, window = "${address(toplevel)}" })`);
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool shown: OverviewState.open && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            screen: modelData
            visible: shown || view.opacity > 0
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-overview"
            WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            readonly property var workspaces: Layout.workspaces(Hyprland.workspaces.values.map(w => ({ id: w.id, name: w.name })))
            readonly property var grid: Layout.grid(workspaces.length, width - 200, height - 160, width / Math.max(1, height), 48, 64)     // gap: 32 + the card's 16 of frame
            readonly property string currentName: Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.name || (Hyprland.focusedWorkspace?.name ?? "")
            property int selected: 0
            function selectCurrent() { if (shown) selected = Math.max(0, workspaces.findIndex(w => w.name === currentName)); }
            onShownChanged: { selectCurrent(); if (shown) view.forceActiveFocus(); }
            onCurrentNameChanged: selectCurrent()        // which special workspace shows is only known a moment after opening

            function windowsOf(ws) {
                const out = [];
                for (const t of Hyprland.toplevels.values) {
                    if (t.workspace?.name !== ws.name) continue;
                    const m = t.monitor ?? Hyprland.focusedMonitor;
                    const place = m && Layout.place(t.lastIpcObject, { x: m.x, y: m.y, width: m.width, height: m.height, scale: m.scale, transform: m.lastIpcObject?.transform ?? 0 }, grid.w, grid.h);
                    if (place) out.push({ key: t.address, toplevel: t, place, floating: t.lastIpcObject.floating ? 1 : 0, recent: t.lastIpcObject.focusHistoryID ?? 0 });
                }
                return out.sort((a, b) => a.floating - b.floating || b.recent - a.recent);       // floating ones on top, the last used one highest
            }

            Item {
                id: view
                anchors.fill: parent
                opacity: win.shown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(150); easing.type: Theme.ease } }
                function step(d) { win.selected = Math.max(0, Math.min(win.workspaces.length - 1, win.selected + d)); }
                Keys.onPressed: event => {
                    const key = event.key;
                    if (key === Qt.Key_Escape) OverviewState.open = false;
                    else if (key === Qt.Key_Left || key === Qt.Key_Backtab) step(-1);
                    else if (key === Qt.Key_Right || key === Qt.Key_Tab) step(1);
                    else if (key === Qt.Key_Up) step(-win.grid.columns);
                    else if (key === Qt.Key_Down) step(win.grid.columns);
                    else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) overview.goTo(win.workspaces[win.selected]);
                    else if (key >= Qt.Key_1 && key <= Qt.Key_9) { const id = key - Qt.Key_0; overview.goTo({ id, name: String(id), special: false }); }
                    else return;
                    event.accepted = true;
                }

                Rectangle { anchors.fill: parent; color: Theme.background }
                MouseArea { anchors.fill: parent; enabled: win.shown; onClicked: OverviewState.open = false }

                Grid {
                    anchors.centerIn: parent
                    columns: win.grid.columns
                    spacing: 32
                    Repeater {
                        model: ScriptModel { values: win.visible ? win.workspaces : []; objectProp: "name" }
                        OverviewCard {
                            required property var modelData
                            required property int index
                            workspace: modelData
                            windows: win.windowsOf(modelData)
                            width: win.grid.w + 16; height: win.grid.h + 64; screenWidth: win.grid.w; screenHeight: win.grid.h
                            current: modelData.name === win.currentName
                            selected: index === win.selected
                            live: win.shown
                            onChosen: overview.goTo(modelData)
                            onWindowChosen: toplevel => overview.goToWindow(toplevel)
                            onWindowClosed: toplevel => overview.close(toplevel)
                            onWindowFloatToggled: toplevel => overview.toggleFloating(toplevel)
                            onWindowMoved: (toplevel, ws) => overview.move(toplevel, ws)
                        }
                    }
                }
            }
        }
    }
}
