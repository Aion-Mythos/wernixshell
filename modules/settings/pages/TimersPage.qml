// Timers & work: how long a focus session and its break are and what happens around them (services/Timers.qml), then the
// project folders, the time per app and the calendar files (services/Work, Usage and Calendars).
import QtQuick
import Quickshell
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Timers & work"

    SectionHeader { text: "Focus session"; description: "Some time of work, then a break. Start one in Today (click the clock), or type focus in Quick." }
    RowGroup {
        StepperRow {
            settingPath: "timers.focus"
            settingId: "timers.focus"
            label: "Focus"; subtext: "Minutes of work."
            value: Settings.timers.focus; from: 5; to: 120; stepSize: 5
            onMoved: v => Settings.set("timers", "focus", v)
        }
        StepperRow {
            settingPath: "timers.rest"
            settingId: "timers.rest"
            label: "Break"; subtext: "Minutes of rest after it."
            value: Settings.timers.rest; from: 1; to: 60
            onMoved: v => Settings.set("timers", "rest", v)
        }
        ToggleRow {
            settingPath: "timers.quiet"
            settingId: "timers.quiet"
            text: "Do Not Disturb while you focus"; subtext: "On when a session starts, off again when it ends."
            checked: Settings.timers.quiet
            onToggled: v => Settings.set("timers", "quiet", v)
        }
    }

    SectionHeader { text: "When the time is up" }
    RowGroup {
        ToggleRow {
            settingPath: "timers.sound"
            settingId: "timers.sound"
            text: "Play a sound"; subtext: "For timers and focus sessions. A message shows either way."
            checked: Settings.timers.sound
            onToggled: v => Settings.set("timers", "sound", v)
        }
    }

    SectionHeader { text: "Work" }
    RowGroup {
        TextFieldRow {
            settingPath: "work.folders"
            settingId: "work.folders"
            label: "Project folders"; subtext: "Git projects in these folders show in the Work tab and in Quick. Names in your home folder, or full paths, with commas between."
            text: Settings.work.folders
            onAccepted: t => { if (t !== Settings.work.folders) Settings.set("work", "folders", t); }
        }
        ToggleRow {
            settingPath: "work.usage"
            settingId: "work.usage"
            text: "Count time per app"; subtext: "Shows today's hours in the Work tab. Kept on this computer only, for 14 days."
            checked: Settings.work.usage
            onToggled: v => Settings.set("work", "usage", v)
        }
        ActionRow {
            settingId: "work.calendars"
            label: "Calendar files"; subtext: "Events from the .ics files in this folder show in Today and remind you 10 minutes before."
            buttonText: "Open folder"
            onActivated: Quickshell.execDetached(["xdg-open", Calendars.folder])
        }
    }

    SectionHeader { text: "Start a timer" }
    RowGroup {
        InfoRow { label: "In Quick"; subtext: "Then a length of time and, if you like, a name."; value: "timer 10m tea" }
        InfoRow { label: "From a terminal"; subtext: "qs -c wernixshell ipc call timers start \"10m tea\"" }
    }
}
