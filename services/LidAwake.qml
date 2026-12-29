// Absolute Awake: while on, closing the lid does not suspend the laptop and nothing else may put it to sleep, so
// downloads, builds and music keep going. It holds a logind "block" inhibitor (no root needed for the active
// session); turning it off, or the shell exiting, lets go of it.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool on: false
    function toggle() { on = !on; }

    Process {
        running: root.on
        onExited: root.on = false      // it failed or was killed: do not stay "on"
        // tail --pid ends with the shell ($PPID of sh), so a crashed shell cannot leave the laptop sleepless.
        command: ["sh", "-c", 'exec systemd-inhibit --what=handle-lid-switch:sleep:idle --who="Wernix Shell" --why="Absolute Awake is on" --mode=block tail --pid=$PPID -f /dev/null']
    }

    // qs -c wernixshell ipc call lidawake toggle   (for a keybind)
    IpcHandler { target: "lidawake"; function toggle(): void { root.toggle(); } }
}
