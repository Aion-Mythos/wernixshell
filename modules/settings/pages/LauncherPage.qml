// Launcher: how it looks, which actions it offers, and the apps you pinned or hid.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Launcher"

    SectionHeader { text: "Layout" }
    RowGroup {
        SelectRow {
            settingPath: "launcher.view"
            settingId: "lau.view"
            label: "View"; subtext: "Grid or list."
            options: [{ value: "grid", label: "Grid" }, { value: "list", label: "List" }]
            current: Settings.launcher.view
            onPicked: v => Settings.set("launcher", "view", v)
        }
        StepperRow {
            settingPath: "launcher.maxShown"
            settingId: "lau.rows"
            label: "Rows visible"; subtext: "Rows before scrolling."
            value: Settings.launcher.maxShown; from: 3; to: 15
            onMoved: v => Settings.set("launcher", "maxShown", v)
        }
    }

    SectionHeader { text: "Actions" }
    RowGroup {
        ToggleRow {
            settingPath: "launcher.enableDangerousActions"
            settingId: "lau.danger"
            text: "Dangerous actions"; subtext: "Type > for power actions."
            checked: Settings.launcher.enableDangerousActions
            onToggled: v => Settings.set("launcher", "enableDangerousActions", v)
        }
    }

    SectionHeader { text: "Your apps" }
    RowGroup {
        ActionRow {
            settingId: "lau.hidden"
            label: "Hidden apps"; subtext: Apps.hiddenByUser.length + " hidden. Right-click an app to hide."
            buttonText: "Show all"
            onActivated: Apps.unhideAll()
        }
        ActionRow {
            settingId: "lau.favs"
            label: "Favourites"; subtext: Settings.launcher.favourites.length + " pinned at the top."
            buttonText: "Clear"
            onActivated: Settings.set("launcher", "favourites", [])
        }
    }
}
