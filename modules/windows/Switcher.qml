// The window switcher: a row of live pictures of all windows, the most recently used first. Alt+Tab opens it on the
// previous window, so one quick tap goes back to that. Tab, Shift+Tab, the arrows, the wheel and the pointer move the
// selection; letting go of Alt, Enter or a click goes there; Delete, the middle button or the cross closes a window; Esc
// leaves everything as it was. In hyprland.lua:
//   hl.bind("ALT + Tab",         hl.dsp.global("wernixshell:switcher"),     { repeating = true })
//   hl.bind("ALT + SHIFT + Tab", hl.dsp.global("wernixshell:switcherBack"), { repeating = true })
//   hl.bind("ALT + code:64",     hl.dsp.global("wernixshell:switcherRelease"), { release = true, transparent = true, ignore_mods = true, non_consuming = true })
// code:64 is the left Alt key; with its name, Hyprland 0.57 skips the bind while Tab is still down.
// Letting go of Alt comes in twice: through that last bind, and as a key release in this window. The bind is the one that
// counts for a quick tap, which is over before the window has the keyboard.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.services
import "../../utils/Windows.js" as Logic

Scope {
    id: root
    GlobalShortcut { appid: "wernixshell"; name: "switcher"; description: "Switch to the next window"; onPressed: { root.move(1); root.held = SwitcherState.open; } }
    GlobalShortcut { appid: "wernixshell"; name: "switcherBack"; description: "Switch to the previous window"; onPressed: { root.move(-1); root.held = SwitcherState.open; } }
    // A release bind: Hyprland sends it every time Alt goes up, also when nothing is open.
    GlobalShortcut { appid: "wernixshell"; name: "switcherRelease"; description: "Go to the selected window"; onReleased: { root.bound = true; root.accept(); } }
    IpcHandler {
        target: "switcher"
        function next(): void { root.move(1); }
        function previous(): void { root.move(-1); }
        function accept(): void { root.accept(); }
        function cancel(): void { root.cancel(); }
    }

    property bool held: false                    // opened with the shortcut, so a modifier is down
    property bool bound: false                   // the release bind works
    property bool mapped: false                  // the window is up (it waits a moment, so a quick tap shows nothing)
    property string screenName: ""
    property var frozen: []                      // the order on opening: it stays put while the switcher is open
    property int selected: -1
    property string picked: ""                   // the address of the selected window
    // New windows join at the end.
    readonly property var windows: {
        const place = w => { const i = frozen.indexOf(w.address); return i < 0 ? frozen.length : i; };
        return SwitcherState.open ? OpenWindows.all.slice().sort((a, b) => place(a) - place(b)) : [];
    }
    onWindowsChanged: {
        if (!SwitcherState.open) return;
        if (windows.length === 0) { Qt.callLater(closeEmpty); return; }
        pick(Logic.selectedAfter(windows.map(w => w.address), picked, selected));
    }
    function closeEmpty() { if (windows.length === 0) SwitcherState.open = false; }
    function pick(index) { selected = index; picked = windows[index]?.address ?? ""; }

    function move(by) {
        if (SwitcherState.open) { pick(Logic.step(selected, by, windows.length)); return; }
        go();                                    // a second tap right after the first
        const all = OpenWindows.all;
        if (all.length === 0) return;
        const here = OpenWindows.firstIsHere || all[0].address === checked;       // Hyprland may not have gone there yet
        const first = Logic.start(all.length, here, by < 0);
        frozen = all.map(w => w.address);
        screenName = Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? "";
        picked = frozen[first]; selected = first;
        SwitcherState.closeOthers();
        SwitcherState.open = true;
        Hyprland.refreshToplevels();             // for the sizes, and which ones are hidden
        // Without the release bind only this window can see Alt go up, so then it comes up right away.
        if (bound) showing.restart(); else mapped = true;
    }
    Timer { id: showing; interval: 100; onTriggered: root.mapped = SwitcherState.open }

    function accept() {
        if (!SwitcherState.open) return;
        const address = picked;
        const wasUp = mapped;
        SwitcherState.open = false;
        if (address === "") return;
        OpenWindows.touch(address);              // the next tap must know, even before Hyprland has said so
        target = address;
        // Giving the keyboard back makes Hyprland focus the last window again, so the command goes out after that event,
        // or after a moment when it does not come (see the overview).
        if (wasUp) released.restart(); else go();
    }
    function cancel() { SwitcherState.open = false; }
    Connections {
        target: SwitcherState
        function onOpenChanged() { if (!SwitcherState.open) { showing.stop(); root.mapped = root.held = false; } }
        function onOtherOpenChanged() { if (SwitcherState.otherOpen) SwitcherState.open = false; }
    }

    Connections {                                // its screen was unplugged
        target: Quickshell
        function onScreensChanged() { if (!Quickshell.screens.some(s => s.name === root.screenName)) root.cancel(); }
    }

    property string target: ""                   // where to go
    property string checked: ""                  // where we should be now
    function go() {
        released.stop();
        if (target === "") return;
        OpenWindows.focus(target);
        checked = target; target = "";
        check.restart();
    }
    Timer { id: released; interval: 120; onTriggered: root.go() }
    // The focus Hyprland gives back can still come after the command: then it is said once more.
    Timer {
        id: check
        interval: 200
        onTriggered: {
            const lost = !SwitcherState.open && Hyprland.activeToplevel?.address !== root.checked && OpenWindows.all.some(w => w.address === root.checked);
            if (lost) OpenWindows.focus(root.checked);
            root.checked = "";
        }
    }
    Connections {
        target: Hyprland
        enabled: root.target !== ""
        function onRawEvent(event) { if (event.name === "activewindowv2" && event.data !== "") root.go(); }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool shown: root.mapped && root.screenName === modelData.name
            screen: modelData
            visible: shown || view.opacity > 0
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-switcher"
            WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            onShownChanged: if (shown) { view.rest = null; view.forceActiveFocus(); }

            property var kept: []                // what fades away after closing
            Connections { target: root; function onWindowsChanged() { if (root.windows.length > 0) win.kept = root.windows; } }

            Item {
                id: view
                anchors.fill: parent
                focus: true
                opacity: win.shown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(110); easing.type: Theme.ease } }
                Keys.onPressed: event => {
                    const key = event.key;
                    if (key === Qt.Key_Escape) root.cancel();
                    else if (key === Qt.Key_Backtab || key === Qt.Key_Left || key === Qt.Key_Up || (key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) root.move(-1);
                    else if (key === Qt.Key_Tab || key === Qt.Key_Right || key === Qt.Key_Down) root.move(1);
                    else if (key === Qt.Key_Home) root.pick(0);
                    else if (key === Qt.Key_End) root.pick(root.windows.length - 1);
                    else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) root.accept();
                    else if (key === Qt.Key_Delete) OpenWindows.close(root.picked);
                    // Typing without the modifier: it went up unnoticed, so don't keep the keyboard any longer.
                    else if (root.held && event.text !== "" && !(event.modifiers & (Qt.AltModifier | Qt.MetaModifier | Qt.ControlModifier))) root.accept();
                    else return;
                    event.accepted = true;
                }
                // Whatever modifier you bound it to; Shift only changes the direction.
                Keys.onReleased: event => {
                    if (event.isAutoRepeat || ![Qt.Key_Alt, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Control].includes(event.key)) return;
                    event.accepted = true;
                    root.accept();
                }

                // The pointer selects once it has really moved: it may just happen to be where the switcher comes up.
                property var rest: null
                function point(index, where) {
                    if (rest === null) rest = where;
                    if (Math.abs(where.x - rest.x) + Math.abs(where.y - rest.y) < 4) return;
                    rest = where;
                    if (index !== root.selected) root.pick(index);
                }

                Rectangle { anchors.fill: parent; color: Theme.c("scrim"); opacity: 0.3 }
                MouseArea { anchors.fill: parent; enabled: win.shown; onClicked: root.cancel() }
                WheelHandler {
                    property int turned: 0
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: e => {
                        turned += e.angleDelta.y || e.angleDelta.x;
                        const notches = Math.trunc(turned / 120);
                        if (notches !== 0) { turned -= notches * 120; root.move(-notches); }
                    }
                }

                CutShape {
                    anchors.centerIn: parent
                    width: row.width + 40; height: row.height + 40
                    fill: Theme.panel
                    topLeft: 28; bottomRight: 28
                    Accessible.role: Accessible.List
                    Accessible.name: "Open windows"
                    MouseArea { anchors.fill: parent }       // clicks between the tiles must not close it
                    WindowRow {
                        id: row
                        x: 20; y: 20
                        room: win.modelData.width - 2 * Math.max(Theme.barLeft, Theme.barRight) - 80
                        maxHeight: Math.round(win.modelData.height * 0.32); minHeight: Math.round(Math.max(110, win.modelData.height * 0.16)); minWidth: 180
                        roomy: true; wheels: false
                        windows: win.visible && root.screenName === win.modelData.name ? (win.shown ? root.windows : win.kept) : []
                        selected: root.selected
                        live: win.shown
                        onChosen: address => { root.picked = address; root.accept(); }
                        onCloseAsked: address => OpenWindows.close(address)
                        onPointed: (index, where) => view.point(index, where)
                    }
                }
            }
        }
    }
}
