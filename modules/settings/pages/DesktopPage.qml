// Desktop: the desktop clock (position, style, size, colour, font) and the music visualiser.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Desktop"

    SectionHeader { text: "Clock" }
    RowGroup {
        ToggleRow {
            settingId: "desk.clock"
            text: "Desktop clock"; subtext: "A big clock on the wallpaper, behind your windows."
            checked: Settings.desktop.clock
            onToggled: v => Settings.set("desktop", "clock", v)
        }
        SelectRow {
            visible: Settings.desktop.clock
            settingId: "desk.clockPos"
            label: "Clock position"; subtext: "Which corner (or the middle) the clock sits in. You can also drag the clock anywhere on the desktop."
            options: [{ value: "topLeft", label: "Top left" }, { value: "topCentre", label: "Top centre" }, { value: "topRight", label: "Top right" },
                      { value: "bottomLeft", label: "Bottom left" }, { value: "bottomCentre", label: "Bottom centre" }, { value: "bottomRight", label: "Bottom right" }, { value: "centre", label: "Centre" }]
            current: Settings.desktop.clockPosition
            onPicked: v => Settings.setMany("desktop", { clockPosition: v, clockX: -1, clockY: -1 })
        }
        SelectRow {
            visible: Settings.desktop.clock
            settingId: "desk.clockStyle"
            label: "Clock style"; subtext: "Poster and Greeting are wide, tracked styles. Big, Stacked and Minimal use the clock font."
            options: [{ value: "poster", label: "Poster" }, { value: "greeting", label: "Greeting" }, { value: "big", label: "Big" }, { value: "stacked", label: "Stacked" }, { value: "minimal", label: "Minimal" }]
            current: Settings.desktop.clockStyle
            onPicked: v => Settings.set("desktop", "clockStyle", v)
        }
        SliderRow {
            visible: Settings.desktop.clock
            settingId: "desk.clockSize"
            icon: "format_size"; label: "Clock size"
            valueLabel: Math.round(Settings.desktop.clockScale * 100) + "%"
            to: 2; value: Settings.desktop.clockScale
            onMoved: v => Settings.set("desktop", "clockScale", Math.max(0.4, Math.round(v * 20) / 20))
        }
        SelectRow {
            visible: Settings.desktop.clock
            settingId: "desk.clockColor"
            label: "Clock colour"; subtext: "Taken from your current theme."
            options: [{ value: "onSurface", label: "Text" }, { value: "primary", label: "Primary" }, { value: "secondary", label: "Secondary" },
                      { value: "tertiary", label: "Tertiary" }, { value: "error", label: "Red" }]
            current: Settings.desktop.clockColor
            onPicked: v => Settings.set("desktop", "clockColor", v)
        }
        SelectRow {
            visible: Settings.desktop.clock
            settingId: "desk.clockFont"
            label: "Clock font"; subtext: "Auto uses each style's own typefaces."
            options: [{ value: "auto", label: "Auto" }, { value: "Syncopate", label: "Syncopate" }, { value: "Michroma", label: "Michroma" }, { value: "Zen Dots", label: "Zen Dots" },
                      { value: "Jura", label: "Jura" }, { value: "Anurati", label: "Anurati (if installed)" }, { value: "Orbitron", label: "Orbitron" }, { value: "Audiowide", label: "Audiowide" }, { value: "Krona One", label: "Krona One" }, { value: "Oxanium", label: "Oxanium" }, { value: "Exo 2", label: "Exo 2" }, { value: "Rajdhani", label: "Rajdhani" }, { value: "Lexend Zetta", label: "Lexend Zetta" }, { value: "Bruno Ace", label: "Bruno Ace" }, { value: "Aldrich", label: "Aldrich" }, { value: "Anta", label: "Anta" }, { value: "Gruppo", label: "Gruppo" }, { value: "Train One", label: "Train One" }, { value: "DotGothic16", label: "DotGothic16" }, { value: "Dela Gothic One", label: "Dela Gothic One" }, { value: "Big Shoulders Display", label: "Big Shoulders Display" },
                      { value: "Space Grotesk", label: "Space Grotesk" }, { value: "Unbounded", label: "Unbounded" }, { value: "Rubik", label: "Rubik" }]
            current: Settings.desktop.clockFont
            onPicked: v => Settings.set("desktop", "clockFont", v)
        }
    }

    SectionHeader { text: "Music" }
    RowGroup {
        ToggleRow {
            settingId: "desk.player"
            text: "Mini music player"; subtext: "A small player on the desktop: cover, title, progress and controls. Shows only while music is open."
            checked: Settings.desktop.player
            onToggled: v => Settings.set("desktop", "player", v)
        }
        SelectRow {
            visible: Settings.desktop.player
            settingId: "desk.playerPos"
            label: "Player position"; subtext: "Which corner (or the middle) the player sits in. You can also drag it anywhere on the desktop."
            options: [{ value: "topLeft", label: "Top left" }, { value: "topCentre", label: "Top centre" }, { value: "topRight", label: "Top right" },
                      { value: "bottomLeft", label: "Bottom left" }, { value: "bottomCentre", label: "Bottom centre" }, { value: "bottomRight", label: "Bottom right" }, { value: "centre", label: "Centre" }]
            current: Settings.desktop.playerPosition
            onPicked: v => Settings.setMany("desktop", { playerPosition: v, playerX: -1, playerY: -1 })
        }
        ToggleRow {
            settingId: "wall.visualiser"
            text: "Music visualiser"; subtext: "Bars along the bottom of the desktop that move with the music. Needs cava; runs only while music plays."
            checked: Settings.wallpaper.visualiser
            onToggled: v => Settings.set("wallpaper", "visualiser", v)
        }
    }

    SectionHeader { text: "Placement" }
    RowGroup {
        ActionRow {
            settingId: "desk.resetPos"
            label: "Reset widget positions"; subtext: "Put the clock and the player back on their position presets."
            buttonText: "Reset"
            onActivated: Settings.setMany("desktop", { clockX: -1, clockY: -1, playerX: -1, playerY: -1 })
        }
    }
}
