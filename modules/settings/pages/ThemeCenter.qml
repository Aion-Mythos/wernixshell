// Theme Center: live preview, the grid of themes, and sub-pages for light/dark, Dynamic colours, which apps follow
// the theme, and panel style.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Theme Center"

    ThemePreview { width: parent.width }

    SectionHeader { text: "Customise" }
    RowGroup {
        NavRow { icon: "contrast"; label: "Light & dark"; subtext: "Light, dark, schedule"; page: "pages/ThemeMode.qml" }
        NavRow { icon: "wallpaper"; label: "Dynamic colours"; subtext: "Wallpaper colours"; page: "pages/ThemeDynamic.qml" }
        NavRow { icon: "apps"; label: "Apply to apps"; subtext: "Apps, terminals, borders"; page: "pages/ThemeApply.qml" }
        NavRow { icon: "rounded_corner"; label: "Panel style"; subtext: "Transparency, corners"; page: "pages/ThemeStyle.qml" }
    }

    SectionHeader { text: "Themes" }
    Item {
        id: grid
        width: parent.width
        // As many columns as fit, at least two.
        readonly property int columns: Math.max(2, Math.floor(width / 190))
        readonly property real cellWidth: (width - (columns - 1) * 16) / columns
        height: flow.height
        // Register for search ("theme.themes"), like the tiles do.
        Component.onCompleted: SettingsState.rows["theme.themes"] = grid
        Flow {
            id: flow
            width: parent.width
            spacing: 16
            Repeater {
                model: Themes.catalogue
                ThemeCard { required property var modelData; theme: modelData; width: grid.cellWidth }
            }
        }
        Label { visible: Themes.catalogue.length === 0; text: "No themes in data/themes."; color: Theme.textDim }
    }
    RowGroup {
        ToggleRow {
            settingId: "theme.showHidden"
            settingPath: "theme.showHidden"
            visible: Themes.hiddenCount > 0 || Settings.theme.showHidden
            text: "Show hidden themes"; subtext: Themes.hiddenCount + " hidden"
            checked: Settings.theme.showHidden
            onToggled: v => Settings.set("theme", "showHidden", v)
        }
        TextFieldRow {
            settingId: "theme.import"
            label: "Import a theme"; subtext: Themes.importMessage !== "" ? Themes.importMessage : "Path of a .json theme, then Enter."
            onAccepted: t => { if (t.trim() !== "") Themes.importFile(t); }
        }
        ActionRow {
            settingId: "theme.reset"
            label: "Reset theme"; subtext: "Back to Wernix dark. Your themes stay."
            buttonText: "Reset"
            onActivated: Themes.reset()
        }
    }
}
