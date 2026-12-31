// Snap layouts: pick a place on the screen for the active window (halves, thirds, quarters...), then windows for the rest.
//   qs -c wernixshell ipc call snap toggle      or      hl.bind("SUPER + Z", hl.dsp.global("wernixshell:snap"))
// Straight to a zone, without a panel (the names are in utils/Snap.js; "tiled" puts it back):
//   qs -c wernixshell ipc call snap to left
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import "../../utils/Snap.js" as Logic

Scope {
    id: root
    GlobalShortcut { appid: "wernixshell"; name: "snap"; description: "Choose a place for the active window"; onPressed: SnapState.toggle() }
    IpcHandler {
        target: "snap"
        function toggle(): void { SnapState.toggle(); }
        function to(zone: string): string {
            const id = Logic.zoneId(zone), back = zone === "tiled" || zone === "back";
            if (id === "" && !back) return "No such zone. There is: tiled, " + Object.keys(Logic.zones).join(", ");
            SnapState.open = false;
            Snapping.look(() => {
                const client = Snapping.active;
                if (!client) return;
                if (back) Snapping.back(client); else Snapping.toggle(client, id, Snapping.monitorOf(client));
            });
            return "ok";
        }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool shown: SnapState.open && SnapState.monitor?.name === modelData.name
            readonly property bool filling: SnapState.stage === "fill"
            screen: modelData
            visible: shown || view.opacity > 0
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-snap"
            WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            // The free zone, on this monitor. It stays while the panel fades away.
            property var spot: ({ x: 0, y: 0, width: 400, height: 300 })
            function start() {
                if (!shown) return;
                if (!filling) { picker.reset(); picker.forceActiveFocus(); return; }
                const r = Snapping.rect(SnapState.free[0], SnapState.monitor), b = Logic.monitorBox(SnapState.monitor);
                spot = { x: r.x - b.x, y: r.y - b.y, width: r.width, height: r.height };
                fill.reset(); fill.forceActiveFocus();
            }
            onShownChanged: start()
            onFillingChanged: start()
            Connections { target: SnapState; function onFreeChanged() { if (win.filling && SnapState.free.length > 0) win.start(); } }

            Item {
                id: view
                anchors.fill: parent
                opacity: win.shown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(110); easing.type: Theme.ease } }
                Rectangle { anchors.fill: parent; color: Theme.c("scrim"); opacity: win.filling ? 0.15 : 0.3 }
                MouseArea { anchors.fill: parent; enabled: win.shown; onClicked: SnapState.open = false }
                SnapPicker {
                    id: picker
                    anchors.centerIn: parent
                    visible: !win.filling
                    room: win.modelData.width - 2 * Math.max(Theme.barLeft, Theme.barRight) - 40
                }
                SnapFill {
                    id: fill
                    visible: win.filling
                    live: win.shown && win.filling
                    x: win.spot.x; y: win.spot.y; width: win.spot.width; height: win.spot.height
                }
            }
        }
    }
}
