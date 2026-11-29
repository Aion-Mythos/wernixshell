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
            settingId: "lau.view"
            label: "View"; subtext: "Big icons in a grid, or a compact list. You can also switch inside the launcher."
            options: [{ value: "grid", label: "Grid" }, { value: "list", label: "List" }]
            current: Settings.launcher.view
            onPicked: v => Settings.set("launcher", "view", v)
        }
        StepperRow {
            settingId: "lau.rows"
            label: "Rows visible"; subtext: "How tall the list may grow before it scrolls."
            value: Settings.launcher.maxShown; from: 3; to: 15
            onMoved: v => Settings.set("launcher", "maxShown", v)
        }
    }

    SectionHeader { text: "Actions" }
    RowGroup {
        ToggleRow {
            settingId: "lau.danger"
            text: "Dangerous actions"; subtext: "Show Log out, Reboot and Shut down when you type > in the launcher."
            checked: Settings.launcher.enableDangerousActions
            onToggled: v => Settings.set("launcher", "enableDangerousActions", v)
        }
    }

    SectionHeader { text: "Your apps" }
    RowGroup {
        ActionRow {
            settingId: "lau.hidden"
            label: "Hidden apps"; subtext: Apps.hiddenByUser.length + " hidden. Hide an app with right-click in the launcher."
            buttonText: "Show all"
            onActivated: Apps.unhideAll()
        }
        ActionRow {
            settingId: "lau.favs"
            label: "Favourites"; subtext: Settings.launcher.favourites.length + " favourite apps, pinned at the top of the launcher."
            buttonText: "Clear"
            onActivated: Settings.set("launcher", "favourites", [])
        }
    }
}
