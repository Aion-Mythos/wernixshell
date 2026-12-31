// Wallpapers: add pictures and videos, pick one from the grid. The few options are for the wallpaper in use, so the
// video ones only show while a video is the wallpaper. With a wallpaper each for light and dark the grid picks for the mode
// that is selected above it, and with a wallpaper for each screen for the screen selected there. Speed, volume and dim stay in shell.json (wallpaper.video*).
import QtQuick
import Quickshell
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/WallpaperSwap.js" as Swap

PageBase {
    id: page
    title: "Wallpapers"

    readonly property string screen: screens.visible ? screens.picking : ""
    readonly property bool video: Wallpapers.isVideo(Wallpapers.on(screen))
    // Pictures and videos keep their own timer and fit.
    readonly property string timerKey: video ? "videoPlaylist" : "slideshow"
    readonly property string fitKey: video ? "videoFill" : "fill"

    AddFiles {}

    RowGroup {
        SelectRow {
            settingPath: "wallpaper." + page.fitKey
            settingId: "wall.fill"
            label: "Fit"
            options: [{ value: "fill", label: "Fill" }, { value: "fit", label: "Fit" }, { value: "stretch", label: "Stretch" }]
                     .concat(page.video ? [] : [{ value: "centre", label: "Centre" }, { value: "tile", label: "Tile" }])
            current: Settings.wallpaper[page.fitKey]
            onPicked: v => Settings.set("wallpaper", page.fitKey, v)
        }
        SelectRow {
            settingPath: "wallpaper.transition"
            settingId: "wall.transition"
            visible: !page.video
            label: "Transition"
            options: [{ value: "hexagons", label: "Hexagons" }, { value: "circle", label: "Circle" }, { value: "pixels", label: "Pixels" }, { value: "ascii", label: "ASCII art" },
                      { value: "fade", label: "Fade" }, { value: "random", label: "Random" }, { value: "none", label: "None" }]
            current: Swap.transition(Settings.wallpaper.transition)
            onPicked: v => Settings.set("wallpaper", "transition", v)
        }
        ToggleRow {
            settingPath: "wallpaper." + page.timerKey
            settingId: "wall.slideshow"
            text: "Change automatically"
            checked: Settings.wallpaper[page.timerKey]
            onToggled: v => Settings.set("wallpaper", page.timerKey, v)
        }
        SelectRow {
            settingPath: "wallpaper." + page.timerKey + "Minutes"
            settingId: "wall.every"
            visible: Settings.wallpaper[page.timerKey]
            label: "Every"
            options: [5, 15, 30, 60, 180, 360].map(m => ({ value: m, label: m < 60 ? m + " minutes" : (m / 60) + (m === 60 ? " hour" : " hours") }))
            current: Settings.wallpaper[page.timerKey + "Minutes"]
            onPicked: v => Settings.set("wallpaper", page.timerKey + "Minutes", v)
        }
        ToggleRow {
            settingPath: "wallpaper.onlyFavourites"
            settingId: "wall.onlyFavourites"
            text: "Only favourites"
            subtext: "For Random, and when it changes by itself"
            checked: Settings.wallpaper.onlyFavourites
            onToggled: v => Settings.set("wallpaper", "onlyFavourites", v)
        }
        ToggleRow {
            settingPath: "wallpaper.videoPaused"
            settingId: "live.play"
            visible: page.video
            text: "Play video"
            checked: !Settings.wallpaper.videoPaused
            onToggled: v => Settings.set("wallpaper", "videoPaused", !v)
        }
        ToggleRow {
            settingPath: "wallpaper.videoMuted"
            settingId: "live.sound"
            visible: page.video
            text: "Sound"
            checked: !Settings.wallpaper.videoMuted
            onToggled: v => Settings.set("wallpaper", "videoMuted", !v)
        }
        ToggleRow {
            settingPath: "wallpaper.videoPauseBattery"
            settingId: "live.battery"
            visible: page.video
            text: "Pause on battery"
            checked: Settings.wallpaper.videoPauseBattery
            onToggled: v => Settings.set("wallpaper", "videoPauseBattery", v)
        }
        ToggleRow {
            settingPath: "wallpaper.perScreen"
            settingId: "wall.perScreen"
            visible: Quickshell.screens.length > 1 || Settings.wallpaper.perScreen
            text: "A wallpaper for each screen"
            checked: Settings.wallpaper.perScreen
            onToggled: v => Settings.set("wallpaper", "perScreen", v)
        }
        ToggleRow {
            settingPath: "wallpaper.separate"
            settingId: "wall.separate"
            text: "Separate wallpapers for light and dark"
            checked: Settings.wallpaper.separate
            onToggled: v => Settings.set("wallpaper", "separate", v)
        }
    }

    WallpaperScreens { id: screens; visible: Settings.wallpaper.perScreen; thumbs: grid }
    WallpaperPair { id: pair; screen: page.screen; visible: Settings.wallpaper.separate; thumbs: grid }
    WallpaperFilter { id: filter; visible: grid.paths.length > 0 }
    WallpaperGrid { id: grid; query: filter.query; starred: filter.starred; paths: Wallpapers.files.concat(BundledWallpapers.files); others: (pair.visible ? pair.shown : []).concat(screens.visible ? Wallpapers.shown : []); screen: page.screen; mode: pair.picking }
}
