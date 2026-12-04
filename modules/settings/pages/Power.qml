// Power: idle timers (the timers themselves run in modules/idle/Idle.qml) and notes on what the shell can't do.
import QtQuick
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
            settingPath: "idle.screenOff"
            settingId: "pow.screenoff"
            label: "Turn the screen off"; subtext: "When idle."
            options: [0, 2, 5, 10, 15, 30].map(n => ({ value: n, label: n === 0 ? "Never" : n + " minutes" }))
            current: Settings.idle.screenOff
            onPicked: v => Settings.set("idle", "screenOff", v)
        }
        SelectRow {
            settingPath: "idle.lock"
            settingId: "pow.autolock"
            label: "Lock the screen"; subtext: "When idle. Needs lock screen."
            options: [0, 5, 10, 15, 30].map(n => ({ value: n, label: n === 0 ? "Never" : n + " minutes" }))
            current: Settings.idle.lock
            onPicked: v => Settings.set("idle", "lock", v)
        }
        SelectRow {
            settingPath: "idle.suspend"
            settingId: "pow.suspend"
            label: "Suspend"; subtext: "When idle."
            options: [0, 5, 10, 15, 30, 60].map(n => ({ value: n, label: n === 0 ? "Never" : n + " minutes" }))
            current: Settings.idle.suspend
            onPicked: v => Settings.set("idle", "suspend", v)
        }
    }

    SectionHeader { text: "Lock screen" }
    RowGroup {
        ActionRow {
            settingId: "pow.lock"
            label: "Lock screen"; subtext: Settings.lock.enabled ? "On. Look and options are in Lock Screen." : "Off. Turn it on in Lock Screen."
            buttonText: "Open"
            onActivated: { SettingsState.query = ""; SettingsState.page = SettingsIndex.pageIndex("LockStudio"); }
        }
    }

    SectionHeader { text: "Good to know" }
    RowGroup {
        InfoRow {
            settingId: "pow.lid"
            label: "Closing the lid"
            subtext: "Suspends. Lid awake keeps it running."
        }
    }
}
