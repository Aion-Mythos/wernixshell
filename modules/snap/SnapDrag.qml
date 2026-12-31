// Snapping by dragging: hold a floating window at a side, a corner or the top of the screen and the place it would take
// lights up; let go and it goes there. Hyprland tells nobody that a window is being dragged, nor where the pointer is
// then, so the drag itself has to say so, with a second bind beside the one that drags (the usual SUPER + left button):
//   hl.bind("SUPER + mouse:272", hl.dsp.global("wernixshell:snapDrag"), { transparent = true, non_consuming = true })
// `transparent` matters: starting a drag blocks every other bind on the same button. Only between its press and its
// release is Hyprland asked where the pointer is, and only while it holds a window that floats.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services
import "../../utils/Snap.js" as Logic

Scope {
    id: root
    GlobalShortcut { appid: "wernixshell"; name: "snapDrag"; description: "Snap the window you are dragging"; onPressed: root.begin(); onReleased: root.end() }

    property bool held: false                    // the button is down
    property int run: 0                          // counts the drags, so a late answer of an old one is ignored
    property double since: 0                     // when this one began
    property var client: null                    // the window that is dragged, as it was at the start
    property var start: null                     // where the pointer was then
    property string zone: ""                     // the one that lights up
    property var monitor: null
    property var spot: ({ x: 0, y: 0, width: 100, height: 100 })
    property var untiled: ({ address: "", time: 0 })       // the last tiled window that started to float

    function begin() {
        stop();
        if (!Settings.snap.drag) return;
        held = true; since = Date.now();
        const mine = ++run;
        SnapState.open = false;
        Snapping.look(() => HyprAsk.ask(["j/cursorpos"], ([point]) => {
            if (!held || mine !== run || !point) return;
            // Hyprland focuses the window it drags. A drag that starts beside every window drags none.
            const c = Snapping.clients.find(c => c.focusHistoryID === 0 && c.floating && !c.fullscreen), near = Snapping.style.border + 40;
            if (!c || point.x < c.at[0] - near || point.y < c.at[1] - near || point.x > c.at[0] + c.size[0] + near || point.y > c.at[1] + c.size[1] + near) { stop(); return; }
            // A tiled window floats while it is dragged, but only then: that drag is Hyprland's own way to move tiles.
            if (untiled.address === c.address && Date.now() - untiled.time < 500) { stop(); return; }
            start = point; client = c;
            again.restart();
        }));
    }
    Timer {
        id: again
        interval: 40
        onTriggered: {
            if (Date.now() - root.since > 120000) { root.stop(); return; }       // the release got lost
            const mine = root.run;
            HyprAsk.ask(["j/activewindow", "j/cursorpos"], ([now, point]) => {
                if (!root.held || mine !== root.run) return;
                if (point) root.follow(point, now);
                again.restart();
            });
        }
    }
    function moved(point) { return Math.abs(point.x - start.x) + Math.abs(point.y - start.y) >= 8; }
    function follow(point, now) {
        const on = Logic.monitorAt(point, Snapping.monitors), next = on && moved(point) && Logic.carried(now, client, point, start) ? Logic.dragZone(point, Logic.monitorBox(on)) : "";
        if (next !== "") {
            const r = Snapping.rect(next, on), b = Logic.monitorBox(on);
            spot = { x: r.x - b.x, y: r.y - b.y, width: r.width, height: r.height };
            monitor = on;
        }
        zone = next;
    }
    function stop() { held = false; run++; again.stop(); zone = ""; client = null; start = null; }

    function end() {
        const was = client, from = start;
        stop();
        if (!was) return;
        const mine = run;
        // Hyprland has ended the drag before it says so here. What it says now counts, not the last picture of the drag:
        // the window must still float (a tiled one is tiled again) and must have moved.
        Snapping.look(() => HyprAsk.ask(["j/cursorpos"], ([point]) => {
            const now = Snapping.find(was.address), on = point ? Logic.monitorAt(point, Snapping.monitors) : null;
            if (mine !== run || !now || !on || !now.floating || now.fullscreen || (now.at[0] === was.at[0] && now.at[1] === was.at[1])) return;
            if (Math.abs(point.x - from.x) + Math.abs(point.y - from.y) < 8 || !Logic.carried(now, was, point, from)) return;
            const to = Logic.dragZone(point, Logic.monitorBox(on));
            if (to === "") return;
            Snapping.snap(now, to, on, was);
            SnapState.offerBeside(Snapping.find(now.address), to, on);
        }));
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "changefloatingmode") {
                const [address, floats] = event.data.split(",");
                if (floats !== "1") return;
                root.untiled = { address: "0x" + address, time: Date.now() };
                if (root.client?.address === root.untiled.address) root.stop();
            } else if (event.name === "closewindow" && root.client?.address === "0x" + event.data) root.stop();
        }
    }
    Connections { target: Settings.snap; function onDragChanged() { root.stop(); } }
    Connections { target: Theme; function onBeginnerChanged() { root.stop(); } }

    // The place that lights up. It takes no input: the pointer belongs to the drag.
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool shown: root.zone !== "" && root.monitor?.name === modelData.name
            screen: modelData
            visible: shown || light.opacity > 0
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-snapdrag"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            Rectangle {
                id: light
                readonly property bool moves: win.shown && opacity > 0       // from one zone to the next
                x: root.spot.x; y: root.spot.y; width: root.spot.width; height: root.spot.height
                radius: Theme.radius(12)
                color: Qt.alpha(Theme.accent, 0.3)
                border { width: 3; color: Theme.accent }
                opacity: win.shown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(110); easing.type: Theme.ease } }
                Behavior on x { enabled: light.moves; NumberAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
                Behavior on y { enabled: light.moves; NumberAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
                Behavior on width { enabled: light.moves; NumberAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
                Behavior on height { enabled: light.moves; NumberAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
            }
        }
    }
}
