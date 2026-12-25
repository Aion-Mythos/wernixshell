// The launcher, in the drawer.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.components
import qs.services

Scope {
    // Lets Hyprland keybinds toggle us. Tapping Super on its own opens the launcher (a release bind, so Super + key
    // combos keep working); the Hyprland Lua config for it:
    //   hl.bind("SUPER + Super_L", hl.dsp.global("wernixshell:launcher"), { release = true })
    GlobalShortcut {
        appid: "wernixshell"             // the shortcut is named "<appid>:<name>"; the default appid would be "quickshell"
        name: "launcher"
        description: "Toggle the app launcher"
        // The Super-tap bind fires when the key is RELEASED, so that is the event we get. If it is ever bound as a normal
        // key press instead, we get a press and then a release: the press toggles and the release must not toggle again.
        property bool sawPress: false
        onPressed: { sawPress = true; LauncherState.toggle(); }
        onReleased: { if (!sawPress) LauncherState.toggle(); sawPress = false; }
    }

    // Also usable from a terminal / keybind: qs -c wernixshell ipc call launcher toggle
    IpcHandler {
        target: "launcher"
        function toggle(): void { LauncherState.toggle(); }
    }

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
