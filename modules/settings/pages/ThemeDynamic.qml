// Dynamic colours: a theme generated from your wallpaper.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/Hex.js" as Hex

PageBase {
    id: page
    title: "Dynamic colours"
    property real dragContrast: Settings.theme.contrast     // the slider shows this while you drag; it saves on release

    SectionHeader { text: "Dynamic" }
    RowGroup {
        ConnectedRect {         // the Dynamic theme tile
            id: dynamicTile
            settingId: "theme.dynamic"
            readonly property bool active: Settings.theme.name === "dynamic"
            width: parent.width; height: 64
            interactive: true
            color: active ? Theme.secondaryContainer : Theme.surface
            Behavior on color { ColorAnimation { duration: Theme.dur(150) } }
            onClicked: Themes.applyDynamic(Settings.theme.mode)
            Row {
                anchors { fill: parent; leftMargin: 16 }
                spacing: 14
                Icon { anchors.verticalCenter: parent.verticalCenter; text: "wallpaper"; size: 26; color: dynamicTile.active ? Theme.onSecondaryContainer : Theme.accent }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Label { text: "Dynamic"; font.pixelSize: 15; color: dynamicTile.active ? Theme.onSecondaryContainer : Theme.text }
                    Label { text: "Colours generated from your wallpaper"; font.pixelSize: 12; color: dynamicTile.active ? Theme.onSecondaryContainer : Theme.textDim }
                }
            }
        }
        ConnectedRect {         // why it failed, if it did
            visible: Theme.dynamicError !== ""
            width: parent.width; height: errorText.implicitHeight + 24
            color: Qt.alpha(Theme.error, 0.15)
            Label { id: errorText; x: 16; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter
                    text: Theme.dynamicError; color: Theme.error; wrapMode: Text.Wrap; font.pixelSize: 13 }
        }
        SelectRow {
            settingPath: "theme.variant"
            settingId: "theme.variant"
            label: "Palette style"; subtext: "How colours are picked."
            options: [{ value: "scheme-tonal-spot", label: "Tonal spot" }, { value: "scheme-content", label: "Content" },
                      { value: "scheme-expressive", label: "Expressive" }, { value: "scheme-fidelity", label: "Fidelity" },
                      { value: "scheme-fruit-salad", label: "Fruit salad" }, { value: "scheme-monochrome", label: "Monochrome" },
                      { value: "scheme-neutral", label: "Neutral" }, { value: "scheme-rainbow", label: "Rainbow" }]
            current: Settings.theme.variant
            onPicked: v => Settings.set("theme", "variant", v)
        }
        SliderRow {
            settingPath: "theme.contrast"
            settingId: "theme.contrast"
            icon: "contrast"; label: "Contrast"
            valueLabel: (page.dragContrast > 0 ? "+" : "") + page.dragContrast.toFixed(1)
            value: (page.dragContrast + 1) / 2
            onMoved: v => page.dragContrast = Math.round((v * 2 - 1) * 10) / 10
            onCommitted: Settings.set("theme", "contrast", page.dragContrast)
        }
        TextFieldRow {
            settingPath: "theme.accentOverride"
            settingId: "theme.accent"
            label: "Accent colour"; subtext: "Hex like 4f9cff. Empty = auto."
            text: Settings.theme.accentOverride
            onAccepted: t => { const h = Hex.normalize(t); if (t.trim() === "" || h !== "") Settings.set("theme", "accentOverride", h); }
        }
        ToggleRow {
            settingId: "theme.locked"
            text: "Lock palette"; subtext: "Keep colours on wallpaper change."
            checked: Settings.theme.locked
            onToggled: v => Themes.lockDynamic(v)
        }
        ActionRow {
            settingId: "theme.saveDynamic"
            visible: Settings.theme.name === "dynamic"
            label: "Save as a theme"; subtext: "Save as your own theme."
            buttonText: "Save"
            onActivated: Themes.saveDynamicAsCustom("Dynamic " + Qt.formatDate(new Date(), "d MMM"))
        }
    }
}
