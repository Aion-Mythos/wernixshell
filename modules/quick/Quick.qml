// Quick: the Alt+Space search popup. One transparent overlay window on the focused monitor that holds the island
// (QuickPanel). Clicking outside closes it. Open it with the global shortcut `wernixshell:quick` or from a terminal:
//   qs -c wernixshell ipc call quick toggle | open | close | query "some text"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.services

Scope {
    // Bind it in hyprland.lua:  hl.bind("ALT + Space", hl.dsp.global("wernixshell:quick"))
    GlobalShortcut {
        appid: "wernixshell"
        name: "quick"
        description: "Open Quick, the search popup"
        onPressed: QuickState.toggle()
    }

    IpcHandler {
        target: "quick"
        function toggle(): void { QuickState.toggle(); }
        function open(): void { QuickState.show(""); }
        function close(): void { QuickState.open = false; }
        function query(text: string): void { QuickState.show(text); }
        function state(): string { return QuickState.open ? "open" : "closed"; }
    }

    // The file search daemon is only wanted while Quick is open.
    Connections {
        target: QuickState
        function onOpenChanged() {
            if (QuickState.open) {
                LauncherState.open = false;                 // one popup at a time
                Wernixd.ref();
                Hyprland.refreshToplevels();
                ClipboardHistory.refresh();
            } else Wernixd.unref();
        }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            // Stay visible while the island shrinks and fades, so closing animates too.
            visible: (QuickState.open || island.opacity > 0.01) && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            WlrLayershell.namespace: "wernixshell-quick"         // the blur rule in SystemTheme matches this name
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: QuickState.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            // A very light veil (under the blur rule's threshold) so the island reads, and a click anywhere else closes.
            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Theme.background, 0.16)
                opacity: QuickState.open ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(180) } }
            }
            MouseArea { anchors.fill: parent; enabled: QuickState.open; onClicked: QuickState.open = false }

            onVisibleChanged: if (visible && QuickState.open) island.reset()
            Connections {
                target: QuickState
                function onOpenChanged() { if (QuickState.open) island.reset(); }
            }

            QuickPanel {
                id: island
                screenWidth: win.width
                anchors.horizontalCenter: parent.horizontalCenter
                y: Theme.barTop + 72 + (QuickState.open ? 0 : -10)
                transformOrigin: Item.Top
                opacity: QuickState.open ? 1 : 0
                scale: QuickState.open ? 1 : 0.94
                Behavior on y { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutQuint } }
                Behavior on opacity { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutQuint } }
            }
        }
    }
}
