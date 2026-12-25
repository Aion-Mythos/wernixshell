// Quick: the Alt+Space search bar. One transparent overlay window on the focused monitor that holds the tongue
// (QuickTongue), which comes down from the top middle of the screen. Clicking outside closes it. Open it
// with the global shortcut `wernixshell:quick` or from a terminal:
//   qs -c wernixshell ipc call quick toggle | open | close | query "some text"
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.services

Scope {
    id: scope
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

    // The file search daemon is only wanted while Quick is open (plus a moment, so the results do not change while the bar closes).
    property bool holdingDaemon: false
    Timer {
        id: releaseDaemon
        interval: 600
        onTriggered: { if (!QuickState.open && scope.holdingDaemon) { scope.holdingDaemon = false; Wernixd.unref(); } }
    }
    Connections {
        target: QuickState
        function onOpenChanged() {
            if (QuickState.open) {
                Drawer.opening("quick");                    // one at a time: the drawers close
                releaseDaemon.stop();
                if (!scope.holdingDaemon) { scope.holdingDaemon = true; Wernixd.ref(); }
                Hyprland.refreshToplevels();
                ClipboardHistory.refresh();
            } else releaseDaemon.restart();
        }
    }

    Connections { target: Drawer; function onOpening(name) { if (name !== "quick") QuickState.open = false; } }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            // Stays up while the tongue goes back up, so closing animates too.
            visible: (QuickState.open || tongue.shown > 0.001) && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            margins { top: Theme.barTop; bottom: Theme.barBottom; left: Theme.barLeft; right: Theme.barRight }      // the rail stays in reach
            color: "transparent"
            WlrLayershell.namespace: "wernixshell-quick"         // the blur rule in SystemTheme matches this name
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: QuickState.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            // No veil: Quick is a bar, not a modal. A click anywhere else just closes it.
            MouseArea { anchors.fill: parent; enabled: QuickState.open; onClicked: QuickState.open = false }

            Connections { target: QuickState; function onOpenChanged() { if (QuickState.open) tongue.reset(); } }

            QuickTongue {
                id: tongue
                property real shown: QuickState.open ? 1 : 0
                Behavior on shown { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutQuint } }
                maxWidth: win.width - 48
                x: Math.round((win.width - width + Theme.barRight - Theme.barLeft) / 2)      // the middle of the screen, not of the room beside the bar
                y: -height * (1 - shown)
                maxHeight: win.height - 24
            }
        }
    }
}
