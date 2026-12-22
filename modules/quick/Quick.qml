// Quick: the Alt+Space search bar. One transparent overlay window on the focused monitor that holds the island
// (QuickIsland): a pill on the top edge that morphs into a KRunner-style bar. Clicking outside closes it. Open it with the global shortcut `wernixshell:quick` or from a terminal:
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
                LauncherState.open = false;                 // one popup at a time
                releaseDaemon.stop();
                if (!scope.holdingDaemon) { scope.holdingDaemon = true; Wernixd.ref(); }
                Hyprland.refreshToplevels();
                ClipboardHistory.refresh();
            } else releaseDaemon.restart();
        }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            // Stays up while the island retracts into the top edge, so closing animates too.
            visible: (!away || island.y > -island.height + 0.5) && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            WlrLayershell.namespace: "wernixshell-quick"         // the blur rule in SystemTheme matches this name
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: QuickState.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            // `away` follows QuickState.open, a beat late when closing: the bar first morphs back into the pill, then the pill retracts.
            property bool away: !QuickState.open
            Timer { id: retract; onTriggered: win.away = true }

            // No veil: Quick is a bar, not a modal. A click anywhere else just closes it.
            MouseArea { anchors.fill: parent; enabled: QuickState.open; onClicked: QuickState.open = false }

            Connections {
                target: QuickState
                function onOpenChanged() {
                    if (QuickState.open) { retract.stop(); win.away = false; island.reset(); }
                    else { retract.interval = island.curHeight > island.pillHeight + 4 ? Theme.dur(330) : 0; retract.restart(); }
                }
            }

            // Attached to the top edge, top centre; slides down out of the edge when summoned and back into it when closed.
            QuickIsland {
                id: island
                screenWidth: win.width
                anchors.horizontalCenter: parent.horizontalCenter
                y: win.away ? -(pillHeight + 2) : 0
                Behavior on y { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutQuint } }
            }
        }
    }
}
