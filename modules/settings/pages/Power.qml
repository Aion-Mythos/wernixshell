// Power: what pbctl does (mode, history, tools; only while pbd runs), idle timers (the timers themselves run in modules/idle/Idle.qml) and notes on what the shell can't do.
import QtQuick
import Quickshell.Io
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/Timers.js" as Format

PageBase {
    id: page
    title: "Power"

    property int keep: 0              // seconds a mode picked here stays; 0 = until changed
    property var samples: []
    property string cutoff: ""
    property string error: ""
    function run(args) { error = ""; tool.command = ["pbctl", ...args]; tool.running = true; }
    function refresh() { if (SettingsState.open) { Pbd.refresh(); history.running = true; } }

    Connections { target: SettingsState; function onOpenChanged() { page.refresh(); } }
    Component.onCompleted: refresh()
    Timer { interval: 5000; repeat: true; running: SettingsState.open && page.visible; onTriggered: page.refresh() }
    Process {
        id: tool
        stderr: StdioCollector { id: toolError }
        onExited: code => { if (code !== 0) page.error = toolError.text.trim(); page.refresh(); }
    }
    Process {
        id: history
        command: ["pbctl", "history", "-n", "5"]
        stdout: StdioCollector {
            onStreamFinished: {
                page.samples = text.split("\n").map(l => l.match(/^\S+ (\d\d:\d\d):\d\d\s+(.+)$/)).filter(m => m).map(m => ({ time: m[1], what: m[2].trim().split(/\s+(?!V|W)/).filter(x => x !== "-").join(", ") })).reverse();
                page.cutoff = text.match(/^Learned cutoff: (.+)$/m)?.[1] ?? "";
            }
        }
    }

    SectionHeader { visible: Pbd.running; text: "Power mode" }
    RowGroup {
        visible: Pbd.running
        footer: page.error
        InfoRow { settingId: "pbd.now"; label: "Now: " + Pbd.profile; subtext: Pbd.reason; value: Pbd.timeLeft >= 0 ? Format.length(Pbd.timeLeft) + " left" : "" }
        SelectRow {
            settingId: "pbd.mode"; label: "Mode"; subtext: "Automatic lets pbd choose."
            options: [{ value: "auto", label: "Automatic" }, { value: "power-saver", label: "Saver" }, { value: "balanced", label: "Balanced" }, { value: "performance", label: "Performance" }]
            current: Pbd.manual ? Pbd.profile : "auto"
            onPicked: v => page.run(v === "auto" ? ["auto"] : page.keep > 0 ? ["hold", v, page.keep + "s"] : ["set", v])
        }
        SelectRow {
            settingId: "pbd.keep"; label: "Keep a picked mode for"
            options: [{ value: 0, label: "Until I change it" }, { value: 1800, label: "30 minutes" }, { value: 3600, label: "1 hour" }, { value: 7200, label: "2 hours" }]
            current: page.keep
            onPicked: v => page.keep = v
        }
    }

    SectionHeader { visible: Pbd.running && page.samples.length > 0; text: "Battery history" }
    RowGroup {
        visible: Pbd.running && page.samples.length > 0
        footer: page.cutoff === "" ? "" : "Learned cutoff: " + page.cutoff
        Repeater {
            model: page.samples
            InfoRow {
                required property var modelData
                required property int index
                settingId: index === 0 ? "pbd.history" : ""
                label: modelData.time; value: modelData.what
            }
        }
    }

    SectionHeader { visible: Pbd.running; text: "Battery tools" }
    RowGroup {
        visible: Pbd.running
        ActionRow { settingId: "pbd.test"; label: "Test the warning"; subtext: "Stays up only on battery. It does not suspend."; buttonText: "Test"; onActivated: page.run(["test-warning", "critical"]) }
        ActionRow { settingId: "pbd.forget"; label: "Forget the learned cutoff"; subtext: "After you replace the battery."; buttonText: "Forget"; destructive: true; onActivated: page.run(["forget-cutoff"]) }
    }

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
            subtext: "Suspends. Absolute Awake keeps it running."
        }
    }
}
