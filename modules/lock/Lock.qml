// The lock screen. OFF until you turn it on in Settings > Lock Screen. Then it locks when you ask (keybind, IPC or the
// "Lock now" button), before the laptop sleeps and when another program asks logind to lock (SleepWatch.qml), and after
// some idle time if you set one (modules/idle).
//   qs -c wernixshell ipc call lock lock
//   hl.bind("SUPER + L", hl.dsp.global("wernixshell:lock"))
// It uses the system's login password through PAM (the "login" service). If the shell ever dies while locked, see
// docs/lock-screen.md for how to get back in.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import qs.config
import qs.services

Scope {
    id: lock
    property string notice: ""                       // what the screen tells you: "Wrong password", ...
    property bool checking: false
    property bool testMode: false                    // set only by testLock: the one lock that may unlock by itself
    property bool held: false                        // session.locked for bindings: that one does not tell when it becomes false
    property bool unlocking: false                   // the password was right; the unlock animation plays, then the session unlocks

    // The monitor that gets the full lock UI when Settings > Lock Screen > Monitors is "primary": the focused one when
    // the lock starts. If it has gone (unplugged while locked) every monitor gets the full UI, so you can always unlock.
    property string primaryName: ""
    readonly property bool primaryExists: Quickshell.screens.some(sc => sc.name === primaryName)
    function pickPrimary() {
        const n = Hyprland.focusedMonitor?.name ?? "";
        return Quickshell.screens.some(sc => sc.name === n) ? n : (Quickshell.screens[0]?.name ?? "");
    }

    // ---- fingerprint (additive: the password always works, and nothing here can lock you out) ----------------------
    // It uses its own PAM service, /etc/pam.d/wernix-fprint (packaging/install-fprint.sh), so the password check is not
    // touched. It is used only when the option is on, the service file exists, fprintd is installed and a finger is enrolled.
    property bool fprintReady: false
    property string fprintHint: ""
    property int fprintTries: 0
    function startFingerprint() {
        fprintTries = 0; fprintHint = "";
        if (Settings.lock.fingerprint) fprintProbe.running = true;
    }
    function stopFingerprint() {
        fprintRetry.stop(); fprintHint = "";
        if (fprint.active) fprint.abort();
    }
    Process {
        id: fprintProbe
        command: ["sh", "-c", "test -f /etc/pam.d/wernix-fprint && command -v fprintd-list >/dev/null && fprintd-list \"$USER\" 2>/dev/null | grep -q -- '- #'"]
        onExited: code => {
            lock.fprintReady = code === 0;
            if (lock.fprintReady && session.locked && !lock.unlocking) { lock.fprintHint = "Touch the fingerprint reader"; fprint.start(); }
        }
    }
    Timer { id: fprintRetry; interval: 1500; onTriggered: if (session.locked && !lock.unlocking && lock.fprintReady) { lock.fprintHint = "Touch the fingerprint reader"; fprint.start(); } }
    PamContext {
        id: fprint
        config: "wernix-fprint"
        user: Quickshell.env("USER")
        onPamMessage: { if (responseRequired) fprint.abort(); }       // this service never asks for typing: if it does, give up on it
        onCompleted: result => {
            if (result === PamResult.Success) { lock.fprintHint = ""; lock.unlock(); return; }
            if (!session.locked || lock.unlocking) return;
            lock.fprintTries++;
            if (lock.fprintTries < 5) { lock.fprintHint = "Fingerprint not recognised"; fprintRetry.restart(); }
            else lock.fprintHint = "Use your password";
        }
        onError: { lock.fprintReady = false; lock.fprintHint = ""; }     // no reader, no fprintd: the fingerprint quietly turns itself off
    }

    // A process started with "no new privileges" (from some sandboxed apps, and everything they start) can never check a
    // password: PAM's setuid helper cannot read it, so even the right one is "wrong". Locking then would trap you.
    FileView { id: procStatus; path: "/proc/self/status"; blockLoading: true }
    function canCheckPassword() { return !/^NoNewPrivs:\s*1/m.test(procStatus.text()); }

    function lockNow() {
        if (!Settings.lock.enabled) {                // the master switch
            Toasts.show("warning", "Not locked", "The lock screen is off. Turn it on in Settings > Lock Screen.", "warning");
            return;
        }
        if (!canCheckPassword()) {
            Toasts.show("warning", "Not locked", "This shell cannot check passwords. Restart it from Hyprland.", "warning");
            return;
        }
        testMode = false; autoUnlock.stop();         // a real lock never unlocks by itself
        if (session.locked) {                        // leave a password that is being typed or checked alone
            if (unlocking) { unlockDelay.stop(); unlocking = false; startFingerprint(); }      // caught while unlocking: stay locked
            return;
        }
        notice = ""; checking = false; unlocking = false;
        primaryName = pickPrimary();
        startFingerprint();
        session.locked = true;
        Sounds.play("lock");
    }
    // Unlock after the animation (a timer always finishes it, so a broken animation can never keep you locked).
    function unlock() {
        // A check that finishes just as the laptop goes to sleep must not leave it unlocked: ask again after waking up.
        if (sleepWatch.sleeping) { startFingerprint(); return; }
        if (Settings.lock.unlockAnim === "none" || Theme.dur(420) === 0) { finishUnlock(); return; }
        unlocking = true;
        unlockDelay.restart();
    }
    // `unlocking` goes last: false brings the lock UI back, which must not flash up on the way out.
    function finishUnlock() { testMode = false; autoUnlock.stop(); stopFingerprint(); session.locked = false; held = session.locked; unlocking = false; Sounds.play("unlock"); }
    Timer { id: unlockDelay; interval: 420; onTriggered: lock.finishUnlock() }

    GlobalShortcut { appid: "wernixshell"; name: "lock"; description: "Lock the screen"; onPressed: lock.lockNow() }
    IpcHandler {
        target: "lock"
        function lock(): void { lock.lockNow(); }
        // For testing: locks, then unlocks by itself after `seconds` (no password needed), so a mistake can't trap you.
        // It does nothing while the screen is already locked, so it can never be used to unlock a real lock.
        function testLock(seconds: int): void {
            if (!Settings.lock.enabled || session.locked) return;
            lock.lockNow();
            lock.testMode = true;                    // after lockNow(), which clears it
            autoUnlock.interval = Math.max(5, seconds) * 1000; autoUnlock.restart();
        }
    }
    Timer { id: autoUnlock; onTriggered: { if (lock.testMode) lock.finishUnlock(); } }

    SleepWatch {
        id: sleepWatch
        ready: !session.locked || session.secure     // secure: the compositor confirmed that the lock covers every screen
        onLockNeeded: lock.lockNow()
        onSleepingChanged: if (!sleeping && session.locked && !lock.unlocking) lock.startFingerprint()      // the reader stops when the laptop sleeps
    }

    // A changed file (an update, a git pull) reloads the shell: the new copy would start unlocked and release the lock, and a
    // screen recording would end without a word.
    // shortcut: files changed meanwhile are only picked up at the next change or restart, reload afterwards if that matters.
    Binding { target: Quickshell; property: "watchFiles"; value: !lock.held && !Capture.unfinished }
    Binding { target: Capture; property: "locked"; value: lock.held }

    WlSessionLock {
        id: session
        locked: false
        onLockedChanged: { lock.held = locked; if (locked) { SwitcherState.open = false; SnapState.open = false; } }     // Alt going up is not seen while locked
        WlSessionLockSurface {
            id: lockSurface
            color: Theme.background
            LockSurface {
                anchors.fill: parent
                secondaryRequested: Settings.lock.monitors === "primary" && lock.primaryExists && lockSurface.screen?.name !== lock.primaryName
                notice: lock.notice
                checking: lock.checking
                unlocking: lock.unlocking
                hint: lock.fprintHint
                onSubmitted: password => {
                    if (lock.checking || lock.unlocking) return;
                    lock.checking = true; lock.notice = "";
                    pam.password = password;
                    if (!pam.start()) { lock.checking = false; pam.password = ""; lock.notice = "Could not check the password"; }
                }
            }
        }
    }

    // The password check. PAM asks for the password with a message; we answer it with what was typed.
    PamContext {
        id: pam
        property string password: ""
        config: "login"
        user: Quickshell.env("USER")
        onPamMessage: { if (responseRequired) respond(password); }
        onCompleted: result => {
            lock.checking = false;
            pam.password = "";
            if (result === PamResult.Success) lock.unlock();
            else { lock.notice = result === PamResult.Failed ? "Wrong password" : "Could not check the password"; Sounds.play("denied"); }
        }
        onError: { lock.checking = false; pam.password = ""; lock.notice = "Could not check the password"; }
    }
    // If the check never finishes, give up on it so the password field comes back and you can try again.
    Timer {
        interval: 25000; running: lock.checking
        onTriggered: { if (pam.active) pam.abort(); pam.password = ""; lock.checking = false; lock.notice = "Could not check the password"; }
    }
}
