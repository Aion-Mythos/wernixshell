// Desktop: the dock, the desktop clock (position, style, size, colour, font) and the music visualiser.
import QtQuick
import qs.components
import qs.config
import qs.modules.wallpaper
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Desktop"
    stickyHeight: 216

    // The real desktop clock, drawn on the wallpaper at 1920 x 1080 and shrunk. It is inert here (drag it on the desktop).
    sticky: Item {
        anchors.fill: parent
        Rectangle {
            id: frame
            anchors { left: parent.left; top: parent.top }
            width: 384; height: 216; color: Theme.surfaceHigh; clip: true
            Image { anchors.fill: parent; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(960, 540); asynchronous: true
                    source: Wallpapers.current !== "" && !Wallpapers.isVideo(Wallpapers.current) ? Paths.url(Wallpapers.current) : "" }
            Item { width: 1920; height: 1080; scale: frame.width / 1920; transformOrigin: Item.TopLeft; enabled: false
                   DesktopClock {} }
            CutCorners {}
        }
    }

    SectionHeader { text: "Dock" }
    RowGroup {
        ToggleRow {
            settingPath: "dock.on"
            settingId: "desk.dock"
            text: "Dock"; subtext: "Touch the bottom edge to show it. Right click an app to pin it. Off while the bar is at the bottom."
            checked: Settings.dock.on
            onToggled: v => Settings.set("dock", "on", v)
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

    SectionHeader { text: "More" }
    RowGroup {
        NavRow { label: "Advanced"; subtext: "Clock colour and font, reset positions"; page: "pages/DesktopAdvanced.qml" }
    }
}
