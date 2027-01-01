// The control panel, in the drawer (ControlPanel.qml): the notifications from the bell in the bar, and quick settings with
// them from the right side.
import QtQuick
import Quickshell
import qs.components
import qs.services

Variants {
    model: Quickshell.screens
    DrawerWindow {
        id: win
        name: "control"; open: Notifs.panelOpen; drawerWidth: 460
        fromRight: Notifs.panelFromRight
        onVisibleChanged: if (!visible && !open) Notifs.panelFromRight = false
        escapes: false                                    // ControlPanel does it: a reply closes first
        onCloseRequested: Notifs.panelOpen = false
        Loader { anchors.fill: parent; active: win.showing; focus: true; sourceComponent: ControlPanel { listOnly: !Notifs.panelFromRight } }
    }
}
