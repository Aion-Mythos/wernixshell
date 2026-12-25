// Locks before the laptop sleeps, whatever started it (the lid, a key, the session menu, the idle timer, another program).
// logind announces every sleep and waits for whoever holds a "delay" inhibitor, up to its InhibitDelayMaxSec (5 s unless
// changed). We hold one all the time, lock on the announcement, and let go once the lock screen is really up.
// It also passes on logind's request to lock this session (`loginctl lock-session`).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../../utils/Logind.js" as Logind

Scope {
    id: root
    property bool ready: true                        // nothing left to wait for: the lock is up, or locking was refused
    property bool sleeping: false                    // from the announcement until the laptop is awake again
    property string sessionPath: ""                  // our session's object path
    signal lockNeeded()

    readonly property bool holding: Settings.lock.enabled && (!sleeping || (giveUp.running && !ready))

    function handle(line) {
        const path = Logind.sessionPath(line);
        if (path !== "") { sessionPath = path; return; }
        const event = Logind.event(line, sessionPath);
        if (event === "sleep") {
            giveUp.restart(); stale.restart();
            lockNeeded();                            // before `sleeping`: until it has locked, `ready` is true and would let go
            sleeping = true;
        } else if (event === "wake") sleeping = false;
        else if (event === "lock") lockNeeded();
    }

    Timer { id: giveUp; interval: 4000 }             // the compositor never confirmed the lock: let go before logind stops waiting
    // If "awake again" never arrives, do not stay in `sleeping`: Lock.qml refuses to unlock meanwhile.
    Timer { id: stale; interval: 10000; onTriggered: root.sleeping = false }

    // Both processes start again 2 s after they end by themselves: soon enough to still catch a sleep that is being held.
    Process {
        running: root.holding && !holdRetry.running
        // tail --pid ends with the shell ($PPID of sh), so a crashed shell cannot slow down every sleep.
        command: ["sh", "-c", 'exec systemd-inhibit --what=sleep --who="Wernix Shell" --why="Lock the screen before sleep" --mode=delay tail --pid=$PPID -f /dev/null']
        onExited: if (root.holding) holdRetry.start()
    }
    Timer { id: holdRetry; interval: 2000 }

    Process {
        running: Settings.lock.enabled && !listenRetry.running
        // First which session is ours and whether a sleep is already under way, then every signal logind sends.
        // setpriv ends the listener with the shell; without it a crash would leave it running for good.
        command: ["sh", "-c", 'm=org.freedesktop.login1; o=/org/freedesktop/login1; '
            + 'gdbus call --system --dest $m --object-path $o --method $m.Manager.GetSession auto; '
            + 'gdbus call --system --dest $m --object-path $o --method org.freedesktop.DBus.Properties.Get $m.Manager PreparingForSleep; '
            + 'exec setpriv --pdeathsig TERM gdbus monitor --system --dest $m']
        stdout: SplitParser { onRead: line => root.handle(line) }
        onExited: if (Settings.lock.enabled) listenRetry.start()
    }
    Timer { id: listenRetry; interval: 2000 }
}
