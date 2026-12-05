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
    SectionHeader { text: "More" }
    RowGroup {
        NavRow { label: "Advanced"; subtext: "Dangerous actions, hidden apps, favourites"; page: "pages/LauncherAdvanced.qml" }
    }
}
