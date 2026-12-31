// Dock: when it shows, how big it is and what is in it.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/Dock.js" as Logic

PageBase {
    id: page
    title: "Dock"
    readonly property var pins: Apps.dockPins

    RowGroup {
        ToggleRow {
            settingPath: "dock.on"
            settingId: "dock.on"
            text: "Dock"; subtext: "Pinned and running apps at the bottom edge. Right click an app to pin it."
            checked: Settings.dock.on
            onToggled: v => Settings.set("dock", "on", v)
        }
        SelectRow {
            settingPath: "dock.show"
            settingId: "dock.show"
            label: "Show"
            options: [{ value: "hide", label: "When touched" }, { value: "empty", label: "On an empty desktop" }, { value: "always", label: "Always" }]
            current: Settings.dock.show
            onPicked: v => Settings.set("dock", "show", v)
        }
        SliderRow {
            visible: Settings.dock.show !== "always"
            settingPath: "dock.delay"
            settingId: "dock.delay"
            icon: "timer"; label: "Hide delay"
            valueLabel: (Settings.dock.delay / 1000).toFixed(2) + " s"
            to: 2000; value: Settings.dock.delay
            onMoved: v => Settings.set("dock", "delay", Math.round(v / 50) * 50)
        }
        SliderRow {
            settingPath: "dock.size"
            settingId: "dock.size"
            icon: "format_size"; label: "Icon size"
            valueLabel: Settings.dock.size + " px"
            to: 56; value: Settings.dock.size
            onMoved: v => Settings.set("dock", "size", Math.max(24, Math.round(v / 2) * 2))
        }
    }

    SectionHeader { text: "Running apps" }
    RowGroup {
        ToggleRow {
            settingPath: "dock.running"
            settingId: "dock.running"
            text: "Show unpinned apps"; subtext: "Open apps join the dock until you close them."
            checked: Settings.dock.running
            onToggled: v => Settings.set("dock", "running", v)
        }
        ToggleRow {
            settingPath: "dock.marks"
            settingId: "dock.marks"
            text: "Running and focused marks"
            checked: Settings.dock.marks
            onToggled: v => Settings.set("dock", "marks", v)
        }
        ToggleRow {
            settingPath: "dock.previews"
            settingId: "dock.previews"
            text: "Window previews"; subtext: "Point at an open app to see its windows. Click one to go to it, middle click to close it."
            checked: Settings.dock.previews
            onToggled: v => Settings.set("dock", "previews", v)
        }
        ToggleRow {
            settingPath: "dock.badges"
            settingId: "dock.badges"
            text: "Unread badges"; subtext: "The number of unread notifications on an app's icon, here and in the launcher."
            checked: Settings.dock.badges
            onToggled: v => Settings.set("dock", "badges", v)
        }
    }

    SectionHeader { text: "Pinned apps"; description: "From left to right. Choose one to move or remove it." }
    RowGroup {
        Repeater {
            model: page.pins.filter(id => Apps.byId(id))
            SelectRow {
                required property string modelData
                label: Apps.byId(modelData)?.name ?? modelData
                options: [{ value: "pinned", label: "Pinned" }, { value: -1, label: "Move left" }, { value: 1, label: "Move right" }, { value: "remove", label: "Remove" }]
                current: "pinned"
                onPicked: v => {
                    if (v === "remove") Settings.set("dock", "pins", Logic.toggle(page.pins, modelData));
                    else if (v !== "pinned") Settings.set("dock", "pins", Logic.move(page.pins, modelData, v));
                }
            }
        }
        SelectRow {
            label: "Add an app"
            options: Apps.entries.filter(e => !page.pins.includes(e.id)).map(e => ({ value: e.id, label: e.name })).sort((a, b) => a.label.localeCompare(b.label))
            onPicked: v => Settings.set("dock", "pins", Logic.toggle(page.pins, v))
        }
        ActionRow {
            label: "Most used apps"; subtext: "Replace the pins with the apps you use most."
            buttonText: "Reset"
            onActivated: Settings.reset("dock", "pins")
        }
    }
}
