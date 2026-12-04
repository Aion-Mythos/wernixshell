// Desktop: the desktop clock (position, style, size, colour, font) and the music visualiser.
import QtQuick
import qs.components
import qs.config
import qs.modules.wallpaper
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Desktop"
    stickyHeight: 270

    // The real desktop clock, drawn on the wallpaper at 1920 x 1080 and shrunk. It is inert here (drag it on the desktop).
    sticky: Item {
        anchors.fill: parent
        Rectangle {
            id: frame
            anchors { left: parent.left; leftMargin: Math.max(0, (parent.width - 1000) / 2); top: parent.top }
            width: 480; height: 270; radius: Theme.radius(14); color: Theme.surfaceHigh; clip: true
            Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(960, 540); asynchronous: true
                    source: Wallpapers.current !== "" && !Wallpapers.isVideo(Wallpapers.current) ? "file://" + Wallpapers.current : "" }
            Item { width: 1920; height: 1080; scale: frame.width / 1920; transformOrigin: Item.TopLeft; enabled: false
                   DesktopClock {} }
            Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; border { width: 1; color: Qt.alpha(Theme.text, 0.18) } }
        }
    }

    SectionHeader { text: "Clock" }
    RowGroup {
        ToggleRow {
            settingPath: "desktop.clock"
            settingId: "desk.clock"
            text: "Desktop clock"; subtext: "Clock on the wallpaper."
            checked: Settings.desktop.clock
            onToggled: v => Settings.set("desktop", "clock", v)
        }
        SelectRow {
            visible: Settings.desktop.clock
            settingId: "desk.clockPos"
            label: "Clock position"; subtext: "Or drag it."
            options: [{ value: "topLeft", label: "Top left" }, { value: "topCentre", label: "Top centre" }, { value: "topRight", label: "Top right" },
                      { value: "bottomLeft", label: "Bottom left" }, { value: "bottomCentre", label: "Bottom centre" }, { value: "bottomRight", label: "Bottom right" }, { value: "centre", label: "Centre" }]
            current: Settings.desktop.clockPosition
            onPicked: v => Settings.setMany("desktop", { clockPosition: v, clockX: -1, clockY: -1 })
        }
        SelectRow {
            settingPath: "desktop.clockStyle"
            visible: Settings.desktop.clock
            settingId: "desk.clockStyle"
            label: "Clock style"
            options: [{ value: "poster", label: "Poster" }, { value: "greeting", label: "Greeting" }, { value: "big", label: "Big" }, { value: "stacked", label: "Stacked" }, { value: "minimal", label: "Minimal" },
                      { value: "digital", label: "Digital (new)" }, { value: "analogMinimal", label: "Analog, minimal" }, { value: "analogClassic", label: "Analog, classic" }, { value: "analogNumbered", label: "Analog, numbered" },
                      { value: "wordEn", label: "Words, English" }, { value: "wordUr", label: "Words, Urdu" },
                      { value: "posterSolid", label: "Poster, solid" }, { value: "posterOutline", label: "Poster, outlined" }, { value: "posterSerif", label: "Poster, serif" }]
            current: Settings.desktop.clockStyle
            onPicked: v => Settings.set("desktop", "clockStyle", v)
        }
        SliderRow {
            settingPath: "desktop.clockScale"
            visible: Settings.desktop.clock
            settingId: "desk.clockSize"
            icon: "format_size"; label: "Clock size"
            valueLabel: Math.round(Settings.desktop.clockScale * 100) + "%"
            to: 2; value: Settings.desktop.clockScale
            onMoved: v => Settings.set("desktop", "clockScale", Math.max(0.4, Math.round(v * 20) / 20))
        }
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

    SectionHeader { text: "Music" }
    RowGroup {
        ToggleRow {
            settingPath: "desktop.player"
            settingId: "desk.player"
            text: "Mini music player"; subtext: "Shows while music plays."
            checked: Settings.desktop.player
            onToggled: v => Settings.set("desktop", "player", v)
        }
        SelectRow {
            visible: Settings.desktop.player
            settingId: "desk.playerPos"
            label: "Player position"; subtext: "Or drag it."
            options: [{ value: "topLeft", label: "Top left" }, { value: "topCentre", label: "Top centre" }, { value: "topRight", label: "Top right" },
                      { value: "bottomLeft", label: "Bottom left" }, { value: "bottomCentre", label: "Bottom centre" }, { value: "bottomRight", label: "Bottom right" }, { value: "centre", label: "Centre" }]
            current: Settings.desktop.playerPosition
            onPicked: v => Settings.setMany("desktop", { playerPosition: v, playerX: -1, playerY: -1 })
        }
        ToggleRow {
            settingPath: "wallpaper.visualiser"
            settingId: "wall.visualiser"
            text: "Music visualiser"; subtext: "Music bars. Needs cava."
            checked: Settings.wallpaper.visualiser
            onToggled: v => Settings.set("wallpaper", "visualiser", v)
        }
    }

    SectionHeader { text: "Placement" }
    RowGroup {
        ActionRow {
            settingId: "desk.resetPos"
            label: "Reset widget positions"; subtext: "Reset clock and player."
            buttonText: "Reset"
            onActivated: Settings.setMany("desktop", { clockX: -1, clockY: -1, playerX: -1, playerY: -1 })
        }
    }
}
