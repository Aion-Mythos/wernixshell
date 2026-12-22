// The dashboard: the bar's clock grows into a panel with the time, weather, music, system use and a calendar.
// Open it by clicking the clock or resting the cursor on it, with a Hyprland keybind (hl.dsp.global("wernixshell:dashboard")) or:
//   qs -c wernixshell ipc call dashboard toggle
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.services

Scope {
    GlobalShortcut {
        appid: "wernixshell"; name: "dashboard"; description: "Toggle the dashboard"
        onPressed: DashboardState.toggle()
    }
    IpcHandler {
        target: "dashboard"
        function toggle(): void { DashboardState.toggle(); }
        function openTab(tab: int): void { DashboardState.show(tab); }           // open on a tab: 0 Dash, 1 Media, 2 Performance, 3 Weather
        function pickFace(): void { DashboardState.show(0); DashboardState.picking = true; }      // opens the picture chooser (for testing)
        function cropTest(file: string): void { DashboardState.show(0); DashboardState.picking = true; DashboardState.cropFile = file; }
        function cropSave(): void { DashboardState.cropSave(); }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: (DashboardState.open || panel.shown > 0.001) && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-popouts"          // shares the popouts' blur rule
            WlrLayershell.keyboardFocus: DashboardState.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            MouseArea { anchors.fill: parent; enabled: DashboardState.open; onClicked: DashboardState.open = false }
            Shortcut { sequence: "Escape"; enabled: DashboardState.open; onActivated: DashboardState.open = false }
            // Sized from the screen: this window has no size of its own until it first shows, and the clock is measured before that.
            DashPanel { id: panel; width: win.modelData.width; height: win.modelData.height; screenName: win.modelData.name }
            onVisibleChanged: if (!visible) panel.ready = false
            Connections {
                target: panel
                function onReadyChanged() {
                    if (panel.ready) DashboardState.grownOn = win.modelData.name;
                    else if (DashboardState.grownOn === win.modelData.name) DashboardState.grownOn = "";
                }
            }
        }
    }
}
