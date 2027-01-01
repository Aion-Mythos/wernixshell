// Power/session actions shown by typing ">" in the launcher.
// "dangerous" ones are hidden unless launcher.enableDangerousActions is true in shell.json.
pragma Singleton
import Quickshell
import qs.config

Singleton {
    readonly property var all: [
        { name: "Lock",     icon: "lock",         cmd: ["qs", "-c", "wernixshell", "ipc", "call", "lock", "lock"], dangerous: false },
        { name: "Packages", icon: "apps",        cmd: ["qs", "-c", "wernixshell", "ipc", "call", "wrx", "toggle"], dangerous: false },
        { name: "Sleep",    icon: "bedtime",      cmd: ["systemctl", "suspend"],      dangerous: false },
        { name: "Log out",  icon: "logout",       cmd: ["sh", "-c", "loginctl terminate-session $XDG_SESSION_ID"], dangerous: true },
        { name: "Reboot",   icon: "restart_alt",  cmd: ["systemctl", "reboot"],       dangerous: true },
        { name: "Shut down", icon: "power_settings_new", cmd: ["systemctl", "poweroff"], dangerous: true }
    ]
    readonly property var available: all.filter(a => Settings.launcher.enableDangerousActions || !a.dangerous)
}
