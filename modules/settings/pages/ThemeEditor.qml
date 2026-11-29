// Edit the colours of the custom theme that is in use. Each box takes a hex colour; the shell updates as you type
// Enter, because the theme file is rewritten and reloaded at once.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/Hex.js" as Hex

PageBase {
    id: page
    readonly property var entry: Themes.find(Settings.theme.name)
    title: entry?.custom ? "Edit " + entry.label : "Edit theme"

    // [key, what it is]
    readonly property var keys: [
        ["background", "Window background"], ["surfaceContainer", "Panels"], ["surfaceContainerHigh", "Buttons and fields"],
        ["onSurface", "Text"], ["onSurfaceVariant", "Dimmed text"], ["primary", "Accent"], ["onPrimary", "Text on the accent"],
        ["secondary", "Secondary accent"], ["tertiary", "Third accent"], ["outlineVariant", "Outlines"],
        ["error", "Error"], ["success", "Success"], ["warning", "Warning"], ["info", "Information"]
    ]

    ThemePreview { width: parent.width }
    Label { visible: !page.entry?.custom; width: parent.width; wrapMode: Text.Wrap; color: Theme.textDim
            text: "Only your own themes can be edited. Use Duplicate on a theme card to make a copy first." }
    SectionHeader { visible: page.entry?.custom ?? false; text: "Colours" }
    RowGroup {
        visible: page.entry?.custom ?? false
        TextFieldRow {
            label: "Name"
            text: page.entry?.label ?? ""
            onAccepted: t => Themes.rename(Settings.theme.name, t)
        }
        Repeater {
            model: page.entry?.custom ? page.keys : []
            TextFieldRow {
                required property var modelData
                label: modelData[1]; subtext: modelData[0]
                text: Theme.tokens[modelData[0]] ?? ""
                onAccepted: t => { const h = Hex.normalize(t); if (h !== "" && h !== text) Themes.setColour(Settings.theme.name, modelData[0], h); }
            }
        }
    }
}
