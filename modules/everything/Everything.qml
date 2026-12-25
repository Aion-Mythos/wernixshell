// The biggest dashboard: your day, the computer, the music, the switches and the notifications at once (Board.qml). It comes
// down from the top over the whole screen beside the rail. Open it with the button at the top middle of the screen
// (TopButton.qml), a Hyprland keybind (hl.dsp.global("wernixshell:everything")) or:
//   qs -c wernixshell ipc call everything toggle
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.services

Scope {
    GlobalShortcut {
        appid: "wernixshell"; name: "everything"; description: "Toggle the biggest dashboard"
        onPressed: DashboardState.everything = !DashboardState.everything
    }
    IpcHandler {
        target: "everything"
        function toggle(): void { DashboardState.everything = !DashboardState.everything; }
        function open(): void { DashboardState.everything = true; }
        function close(): void { DashboardState.everything = false; }
    }

    Variants {
        model: Quickshell.screens
        DrawerWindow {
            id: win
            name: "everything"; open: DashboardState.everything; full: true; fromTop: true
            keyboard: WlrKeyboardFocus.OnDemand
            escapes: !(board.item?.inside ?? false)
            onCloseRequested: DashboardState.everything = false
            Shortcut { sequences: ["Ctrl+Tab", "Ctrl+Shift+Tab"]; enabled: DashboardState.everything; onActivated: TodayState.view = 1 - TodayState.view }

            Loader { id: board; active: win.showing; focus: true; anchors.fill: parent; source: "Board.qml" }
            EdgeTab {      // back up again, where the button was
                x: win.screen.width / 2 - win.margins.left - 32 - width / 2; y: -32
                height: 24; icon: "expand_less"; tip: "Close the dashboard"
                onClicked: DashboardState.everything = false
            }
        }
    }
}
