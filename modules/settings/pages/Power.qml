// Power: idle timers (the timers themselves run in modules/idle/Idle.qml) and notes on what the shell can't do.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Power"

    SectionHeader { text: "Idle timers" }
    RowGroup {
        SelectRow {
            settingId: "pow.screenoff"
            label: "Turn the screen off"; subtext: "After no keyboard or mouse input. Apps playing video keep it on."
            options: [0, 2, 5, 10, 15, 30].map(n => ({ value: n, label: n === 0 ? "Never" : n + " minutes" }))
            current: Settings.idle.screenOff
            onPicked: v => Settings.set("idle", "screenOff", v)
        }
        SelectRow {
            settingId: "pow.autolock"
            label: "Lock the screen"; subtext: "After no keyboard or mouse input. Needs the lock screen switched on below."
            options: [0, 5, 10, 15, 30].map(n => ({ value: n, label: n === 0 ? "Never" : n + " minutes" }))
            current: Settings.idle.lock
            onPicked: v => Settings.set("idle", "lock", v)
        }
        SelectRow {
            settingId: "pow.suspend"
            label: "Suspend"; subtext: "Put the computer to sleep after no input."
            options: [0, 5, 10, 15, 30, 60].map(n => ({ value: n, label: n === 0 ? "Never" : n + " minutes" }))
            current: Settings.idle.suspend
            onPicked: v => Settings.set("idle", "suspend", v)
        }
    }

    SectionHeader { text: "Lock screen" }
    RowGroup {
        ToggleRow {
            settingId: "pow.lock"
            text: "Lock screen (experimental)"
            subtext: "Off by default. When on, you can lock with the keybind or the button below; it asks for your login password. Idle never locks on its own."
            checked: Settings.lock.enabled
            onToggled: v => Settings.set("lock", "enabled", v)
        }
        ActionRow {
            visible: Settings.lock.enabled
            label: "Lock now"; subtext: "Be ready to type your password. If you get stuck, see docs/lock-screen.md."
            buttonText: "Lock"
            onActivated: Quickshell.execDetached(["qs", "-c", "wernixshell", "ipc", "call", "lock", "lock"])
        }
    }

    SectionHeader { text: "Good to know" }
    RowGroup {
        InfoRow {
            settingId: "pow.lid"
            label: "Closing the lid"
            subtext: "Handled by systemd-logind (it suspends by default). Edit HandleLidSwitch in /etc/systemd/logind.conf to change it."
        }
    }
}
