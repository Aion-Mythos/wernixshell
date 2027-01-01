// Quick settings in Ricer's Dream, in the drawer, out of the right side of the screen (ControlPanel.qml).
import QtQuick
import Quickshell
import qs.components
import qs.services

Variants {
    model: Quickshell.screens
    DrawerWindow {
        id: win
        name: "control"; open: Notifs.panelOpen; drawerWidth: 460
        fromRight: true
        escapes: false                                    // ControlPanel does it: a menu closes first
        onCloseRequested: Notifs.panelOpen = false
        Loader { anchors.fill: parent; active: win.showing; focus: true; sourceComponent: ControlPanel {} }
    }
}
