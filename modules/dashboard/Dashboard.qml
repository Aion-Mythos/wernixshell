// The dashboard: a few large things with room around them (Board.qml), to read from across the room. It comes
// down from the top over the whole screen beside the rail. Open it with the button at the top middle of the screen
// (TopButton.qml), a Hyprland keybind (hl.dsp.global("wernixshell:dashboard")) or:
//   qs -c wernixshell ipc call dashboard toggle. How it looks: Settings > Dashboard.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.services

Scope {
    GlobalShortcut {
        appid: "wernixshell"; name: "dashboard"; description: "Toggle the dashboard"
        onPressed: DashboardState.toggle()
    }
    IpcHandler {
        target: "dashboard"
        function toggle(): void { DashboardState.toggle(); }
        function open(): void { DashboardState.open = true; }
        function close(): void { DashboardState.open = false; }
        // From when the day was a part of the dashboard: 0 Today, 1 Work, 2 Music. Kept for your keybinds.
        function openTab(tab: int): void { if (tab < 2) TodayState.show(tab); else DashboardState.open = true; }
    }

    Variants {
        model: Quickshell.screens
        DrawerWindow {
            id: win
            name: "dashboard"; open: DashboardState.open; full: true; fromTop: true
            keyboard: WlrKeyboardFocus.OnDemand
            onCloseRequested: DashboardState.open = false

            Loader { active: win.showing; focus: true; anchors.fill: parent; source: "Board.qml" }
            EdgeTab {      // back up again, where the button was
                x: win.screen.width / 2 - win.margins.left - 32 - width / 2; y: -32
                height: 24; icon: "expand_less"; tip: "Close the dashboard"
                onClicked: DashboardState.open = false
            }
        }
    }
}
