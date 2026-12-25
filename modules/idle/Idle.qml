// Idle actions: lock, turn the screen off and/or suspend after no input for N minutes (set on the Power page).
// IdleMonitor asks the compositor to tell us when the user has been idle; apps that inhibit idle
// (video players, presentations) are respected. Suspending locks first, like every
// other sleep: see modules/lock/SleepWatch.qml.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services

Scope {
    // A warning toast 30 seconds before the screen turns off (move the mouse to stay awake).
    IdleMonitor {
        enabled: Settings.idle.screenOff > 0
        timeout: Math.max(5, Settings.idle.screenOff * 60 - 30)
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && !KeepAwake.on) Toasts.show("bedtime", "Screen turning off soon", "Move the mouse to keep it on.", "warning")
    }
    // Lock the screen after a while without input (needs the lock screen switched on in Settings > Power).
    IdleMonitor {
        enabled: Settings.idle.lock > 0 && Settings.lock.enabled
        timeout: Settings.idle.lock * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && !KeepAwake.on) Quickshell.execDetached(["qs", "-c", "wernixshell", "ipc", "call", "lock", "lock"])
    }
    IdleMonitor {
        enabled: Settings.idle.screenOff > 0
        timeout: Settings.idle.screenOff * 60          // seconds
        respectInhibitors: true
        // Hyprland 0.57 Lua dispatchers: dpms off while idle, back on when the user returns.
        onIsIdleChanged: if (!isIdle || !KeepAwake.on) Hyprland.dispatch(`hl.dsp.dpms({ action = "${isIdle ? "off" : "on"}" })`)
    }
    IdleMonitor {
        enabled: Settings.idle.suspend > 0
        timeout: Settings.idle.suspend * 60
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && !KeepAwake.on && !LidAwake.on) Quickshell.execDetached(["systemctl", "suspend"])
    }
}
