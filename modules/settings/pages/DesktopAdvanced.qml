// Desktop > Advanced: the desktop clock's colour and font, and putting the dragged widgets back.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Advanced"

    SectionHeader { text: "Clock" }
    RowGroup {
        SelectRow {
            settingPath: "desktop.clockColor"
            visible: Settings.desktop.clock
            settingId: "desk.clockColor"
            label: "Clock colour"; subtext: "From your theme."
            options: [{ value: "onSurface", label: "Text" }, { value: "primary", label: "Primary" }, { value: "secondary", label: "Secondary" },
                      { value: "tertiary", label: "Tertiary" }, { value: "error", label: "Red" }]
            current: Settings.desktop.clockColor
            onPicked: v => Settings.set("desktop", "clockColor", v)
        }
        SelectRow {
            settingPath: "desktop.clockFont"
            visible: Settings.desktop.clock
            settingId: "desk.clockFont"
            label: "Clock font"; subtext: "Auto = style's own."
            options: [{ value: "auto", label: "Auto" }, { value: "Syncopate", label: "Syncopate" }, { value: "Michroma", label: "Michroma" }, { value: "Zen Dots", label: "Zen Dots" },
                      { value: "Jura", label: "Jura" }, { value: "Anurati", label: "Anurati (if installed)" }, { value: "Orbitron", label: "Orbitron" }, { value: "Audiowide", label: "Audiowide" }, { value: "Krona One", label: "Krona One" }, { value: "Oxanium", label: "Oxanium" }, { value: "Exo 2", label: "Exo 2" }, { value: "Rajdhani", label: "Rajdhani" }, { value: "Lexend Zetta", label: "Lexend Zetta" }, { value: "Bruno Ace", label: "Bruno Ace" }, { value: "Aldrich", label: "Aldrich" }, { value: "Anta", label: "Anta" }, { value: "Gruppo", label: "Gruppo" }, { value: "Train One", label: "Train One" }, { value: "DotGothic16", label: "DotGothic16" }, { value: "Dela Gothic One", label: "Dela Gothic One" }, { value: "Big Shoulders Display", label: "Big Shoulders Display" },
                      { value: "Space Grotesk", label: "Space Grotesk" }, { value: "Unbounded", label: "Unbounded" }, { value: "Rubik", label: "Rubik" }]
            current: Settings.desktop.clockFont
            onPicked: v => Settings.set("desktop", "clockFont", v)
        }
    }

    SectionHeader { text: "Placement" }
    RowGroup {
        ActionRow {
            destructive: true
            settingId: "desk.resetPos"
            label: "Reset widget positions"; subtext: "Reset clock and player."
            buttonText: "Reset"
            onActivated: Settings.setMany("desktop", { clockX: -1, clockY: -1, playerX: -1, playerY: -1 })
        }
    }
}
