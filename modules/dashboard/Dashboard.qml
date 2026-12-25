// The dashboard: how the computer is doing, you and your music, over the whole screen beside the rail (Board.qml). Escape
// closes. Open it with the button in the bar, a Hyprland keybind (hl.dsp.global("wernixshell:dashboard")) or:
//   qs -c wernixshell ipc call dashboard toggle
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
        function pickFace(): void { DashboardState.open = true; DashboardState.picking = true; }      // opens the picture chooser (for testing)
        function cropTest(file: string): void { pickFace(); DashboardState.cropFile = file; }
        function cropSave(): void { DashboardState.cropSave(); }
    }

    Variants {
        model: Quickshell.screens
        DrawerWindow {
            id: win
            name: "dashboard"; open: DashboardState.open; full: true
            keyboard: WlrKeyboardFocus.OnDemand
            escapes: !DashboardState.picking
            onCloseRequested: DashboardState.open = false
            Shortcut { sequence: "Escape"; enabled: DashboardState.open && DashboardState.picking; onActivated: DashboardState.picking = false }

            Loader {
                active: win.showing                        // built only while the dashboard is showing
                focus: true
                anchors.fill: parent
                opacity: DashboardState.picking ? 0 : 1
                source: "Board.qml"
            }
            FacePicker { visible: DashboardState.picking; width: Math.min(900, parent.width); height: parent.height; anchors.horizontalCenter: parent.horizontalCenter }
        }
    }
}
