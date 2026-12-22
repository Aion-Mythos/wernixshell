// A full-screen, transparent overlay window that appears on the focused monitor while the
// launcher is open. Clicking outside the panel closes it.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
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
        function onOpenChanged() { if (LauncherState.open) QuickState.open = false; }       // one popup at a time
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            // Stay visible while the panel fades out, so closing animates too.
            visible: (LauncherState.open || panel.opacity > 0) && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            WlrLayershell.namespace: "wernixshell-launcher"      // the blur rule matches this name
            exclusionMode: ExclusionMode.Ignore                  // don't push other windows around
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: LauncherState.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None   // typing reaches us only while open

            // Everything behind the panel is dimmed and (through the Hyprland blur rule in SystemTheme) blurred, and
            // this area takes every click, so the desktop underneath can't be used while the launcher is open.
            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Theme.background, 0.40)
                opacity: LauncherState.open ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(180) } }
            }
            MouseArea { anchors.fill: parent; enabled: LauncherState.open; onClicked: LauncherState.open = false }

            // Reset the panel each time it opens: when the window appears, or when it is reopened mid fade-out.
            onVisibleChanged: if (visible && LauncherState.open) panel.reset()
            Connections {
                target: LauncherState
                function onOpenChanged() { if (LauncherState.open) panel.reset(); }
            }

            Panel {
                id: panel
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.16 + (LauncherState.open ? 0 : 14)       // slides up a little as it opens
                transformOrigin: Item.Top
                opacity: LauncherState.open ? 1 : 0
                scale: LauncherState.open ? 1 : 0.96
                Behavior on y { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutQuint } }
                Behavior on opacity { NumberAnimation { duration: Theme.dur(170); easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutQuint } }
            }
        }
    }
}
