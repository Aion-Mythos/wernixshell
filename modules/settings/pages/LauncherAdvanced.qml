// Launcher > Advanced: power actions in the launcher, and the apps you pinned or hid.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Advanced"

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
            destructive: true
            settingId: "lau.favs"
            label: "Favourites"; subtext: Settings.launcher.favourites.length + " pinned at the top."
            buttonText: "Clear"
            onActivated: Settings.set("launcher", "favourites", [])
        }
    }
}
