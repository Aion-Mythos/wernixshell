// The power menu: a drawer with five bands as high as the screen, for lock, sleep, log out, restart and shut down. The ones
// that end your session need a second press, so a stray click can't close everything. The arrow keys or a first letter
// choose a band, Enter presses it.
//   qs -c wernixshell ipc call session toggle      or      hl.bind("SUPER + SHIFT + E", hl.dsp.global("wernixshell:session"))
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.components
import qs.services

Scope {
    id: session
    property int current: 0                             // the chosen band
    property string armed: ""                           // the action waiting for its confirming second press
    onCurrentChanged: armed = ""

    readonly property var actions: [
        { id: "lock", icon: "lock", label: "Lock", confirm: false, cmd: ["qs", "-c", "wernixshell", "ipc", "call", "lock", "lock"] },
        { id: "sleep", icon: "bedtime", label: "Sleep", confirm: false, cmd: ["systemctl", "suspend"] },
        { id: "logout", icon: "logout", label: "Log out", confirm: true, cmd: ["sh", "-c", 'loginctl terminate-session "$XDG_SESSION_ID"'] },
        { id: "reboot", icon: "restart_alt", label: "Restart", confirm: true, cmd: ["systemctl", "reboot"] },
        { id: "poweroff", icon: "power_settings_new", label: "Shut down", confirm: true, cmd: ["systemctl", "poweroff"] }
    ]
    function press(a) {
        if (a.confirm && armed !== a.id) { armed = a.id; confirmTimer.restart(); return; }
        SessionState.open = false;
        Quickshell.execDetached(a.cmd);
    }
    // The pointer chooses a band once it moves: the drawer sliding under a still one must not.
    property var pointer: null
    function point(index, where) {
        if (!pointer) pointer = where;
        else if (Math.abs(pointer.x - where.x) + Math.abs(pointer.y - where.y) > 4) current = index;
    }
    // The next band that starts with this letter ("l" goes from Lock to Log out).
    function jump(letter) {
        const n = actions.length;
        for (let i = 1; i <= n && letter !== ""; i++)
            if (actions[(current + i) % n].label.charAt(0).toLowerCase() === letter.toLowerCase()) { current = (current + i) % n; return; }
    }
    Timer { id: confirmTimer; interval: 4000; onTriggered: session.armed = "" }
    Connections { target: SessionState; function onOpenChanged() { session.armed = ""; session.pointer = null; if (SessionState.open) session.current = 0; } }

    GlobalShortcut { appid: "wernixshell"; name: "session"; description: "Open the session menu"; onPressed: SessionState.toggle() }
    IpcHandler { target: "session"; function toggle(): void { SessionState.toggle(); } }

    Variants {
        model: Quickshell.screens
        DrawerWindow {
            id: win
            name: "session"; open: SessionState.open; drawerWidth: 360
            onCloseRequested: SessionState.open = false
            Column {
                id: bands
                anchors { fill: parent; margins: -32 }          // over the drawer's own margins, to its edges
                focus: true
                Keys.onUpPressed: session.current = Math.max(0, session.current - 1)
                Keys.onDownPressed: session.current = Math.min(session.actions.length - 1, session.current + 1)
                Keys.onReturnPressed: e => { if (!e.isAutoRepeat) session.press(session.actions[session.current]); }
                Keys.onEnterPressed: e => { if (!e.isAutoRepeat) session.press(session.actions[session.current]); }
                Keys.onPressed: e => session.jump(e.text)
                Repeater {
                    model: session.actions
                    SessionBand {
                        required property var modelData
                        required property int index
                        width: bands.width; height: bands.height / session.actions.length
                        icon: modelData.icon; label: modelData.label
                        chosen: session.current === index; armed: session.armed === modelData.id
                        farTop: index === 0 ? 56 : 0; farBottom: index === session.actions.length - 1 ? 56 : 0; mirrored: win.right
                        onPointed: where => session.point(index, where)
                        onPressed: { session.current = index; session.press(modelData); }
                    }
                }
            }
        }
    }
}
