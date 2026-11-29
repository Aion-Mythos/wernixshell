// The lock screen. OFF until you turn it on in Settings > Power, and it only locks when you ask (keybind, IPC or the
// "Lock now" button): nothing locks the session on its own.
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

    function lockNow() {
        if (!Settings.lock.enabled) return;          // the master switch
        notice = ""; checking = false;
        session.locked = true;
    }

    GlobalShortcut { appid: "wernixshell"; name: "lock"; description: "Lock the screen"; onPressed: lock.lockNow() }
    IpcHandler {
        target: "lock"
        function lock(): void { lock.lockNow(); }
        // For testing: locks, then unlocks by itself after `seconds` (no password needed), so a mistake can't trap you.
        function testLock(seconds: int): void { if (!Settings.lock.enabled) return; lock.lockNow(); autoUnlock.interval = Math.max(5, seconds) * 1000; autoUnlock.restart(); }
    }
    Timer { id: autoUnlock; onTriggered: session.locked = false }

    WlSessionLock {
        id: session
        locked: false
        WlSessionLockSurface {
            color: Theme.background
            LockSurface {
                anchors.fill: parent
                notice: lock.notice
                checking: lock.checking
                onSubmitted: password => {
                    if (lock.checking) return;
                    lock.checking = true; lock.notice = "";
                    pam.password = password;
                    pam.start();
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
            if (result === PamResult.Success) session.locked = false;
            else lock.notice = result === PamResult.Failed ? "Wrong password" : "Could not check the password";
        }
        onError: { lock.checking = false; lock.notice = "Could not check the password"; }
    }
}
