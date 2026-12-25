// The Today drawer, opened by the clock: your day with its tasks, and your projects. Ctrl+Tab or the left and right arrows
// change the view, Escape closes. Also a Hyprland keybind (hl.dsp.global("wernixshell:today")) or:
//   qs -c wernixshell ipc call today toggle
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.services

Scope {
    GlobalShortcut {
        appid: "wernixshell"; name: "today"; description: "Toggle your day and tasks"
        onPressed: TodayState.toggle()
    }
    IpcHandler {
        target: "today"
        function toggle(): void { TodayState.toggle(); }
        function open(view: int): void { TodayState.show(view); }           // 0 Today, 1 Work
        function close(): void { TodayState.open = false; }
    }

    Variants {
        model: Quickshell.screens
        DrawerWindow {
            id: win
            name: "today"; open: TodayState.open; drawerWidth: 860
            keyboard: WlrKeyboardFocus.OnDemand
            onCloseRequested: TodayState.open = false
            // A text field with words in it has the keyboard: the arrows are for it.
            readonly property bool typing: views.Window.activeFocusItem?.cursorRectangle !== undefined && views.Window.activeFocusItem.text !== ""
            Shortcut { sequences: ["Ctrl+Tab", "Ctrl+Shift+Tab"]; enabled: TodayState.open; onActivated: TodayState.view = 1 - TodayState.view }
            Shortcut { sequences: ["Right", "Left"]; enabled: TodayState.open && !win.typing; onActivated: TodayState.view = 1 - TodayState.view }

            TabBar { id: header; width: parent.width }
            Loader {
                id: views
                active: win.showing                        // build the views only while the drawer is showing
                focus: true
                y: header.height + 20; width: parent.width; height: parent.height - y
                source: ["TodayTab.qml", "WorkTab.qml"][TodayState.view]
                onLoaded: fade.restart()
                NumberAnimation { id: fade; target: views; property: "opacity"; from: 0; to: 1; duration: Theme.dur(200); easing.type: Easing.OutCubic }
            }
        }
    }
}
