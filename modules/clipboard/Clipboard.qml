// Clipboard history (Super+V): the things you copied, text and pictures, in the drawer with the list on the left and the
// selected one large on the right. The history itself is kept by cliphist, which your Hyprland config starts
// (wl-paste --watch cliphist store). Open it with:
//   qs -c wernixshell ipc call clipboard toggle      or      hl.bind("SUPER + V", hl.dsp.global("wernixshell:clipboard"))
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.components
import qs.services

Scope {

    GlobalShortcut { appid: "wernixshell"; name: "clipboard"; description: "Open the clipboard history"; onPressed: ClipboardState.toggle() }
    IpcHandler { target: "clipboard"; function toggle(): void { ClipboardState.toggle(); } }

    // Read the history each time the panel opens.
    Connections { target: ClipboardState; function onOpenChanged() { if (ClipboardState.open) { ClipboardHistory.query = ""; ClipboardHistory.refresh(); } } }

    Variants {
        model: Quickshell.screens
        DrawerWindow {
            name: "clipboard"; title: "Clipboard"; open: ClipboardState.open; drawerWidth: 860
            onCloseRequested: ClipboardState.open = false
            corner: ClearAll {}
            ClipboardPanel { anchors.fill: parent }
        }
    }
}
