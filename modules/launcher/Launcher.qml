// The launcher, in the drawer.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.services

Scope {
    Connections {
        target: LauncherState
        function onOpenChanged() { if (LauncherState.open) Hyprland.refreshToplevels(); }        // ask where the windows are
    }

    Variants {
        model: Quickshell.screens
        DrawerWindow {
            id: win
            name: "launcher"; open: LauncherState.open; drawerWidth: 560
            escapes: false                                // Panel does it: it goes back one step first
            onCloseRequested: LauncherState.open = false
            // Reset the panel each time it opens: when the window appears, or when it is reopened while it slides away.
            onVisibleChanged: if (visible && open) panel.reset()
            Connections { target: LauncherState; function onOpenChanged() { if (LauncherState.open) panel.reset(); } }
            Panel { id: panel; anchors.fill: parent }
        }
    }
}
