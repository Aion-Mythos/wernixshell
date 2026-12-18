// Theme Center > Advanced: themes you hid, importing a theme file, and going back to the default theme.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Advanced"

    SectionHeader { text: "Themes"; description: "Bring in a theme, show the ones you hid, or start over." }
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
            destructive: true
            settingId: "theme.reset"
            label: "Reset theme"; subtext: "Back to Wernix dark. Your themes stay."
            buttonText: "Reset"
            onActivated: Themes.reset()
        }
    }
}
