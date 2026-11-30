// Wallpapers (images): pick one, favourites, random, slideshow, fit mode; adding images is the box at the top.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Wallpapers"

    AddFiles { kind: "image" }

    SectionHeader { text: "Change" }
    RowGroup {
        ActionRow {
            settingId: "wall.random"
            label: "Random wallpaper"; subtext: "Pick another image at random."
            buttonText: "Shuffle"; accent: true
            onActivated: Wallpapers.random(false)
        }
        ToggleRow {
            settingId: "wall.slideshow"
            text: "Slideshow"; subtext: "Change the wallpaper automatically."
            checked: Settings.wallpaper.slideshow
            onToggled: v => Settings.set("wallpaper", "slideshow", v)
        }
        SelectRow {
            visible: Settings.wallpaper.slideshow
            label: "Change every"; subtext: "Time between wallpapers."
            options: [5, 15, 30, 60, 180, 360].map(m => ({ value: m, label: m < 60 ? m + " minutes" : (m / 60) + (m === 60 ? " hour" : " hours") }))
            current: Settings.wallpaper.slideshowMinutes
            onPicked: v => Settings.set("wallpaper", "slideshowMinutes", v)
        }
        SelectRow {
            visible: Settings.wallpaper.slideshow
            label: "Pick from"; subtext: "Use all images or only your favourites."
            options: [{ value: false, label: "All images" }, { value: true, label: "Favourites" }]
            current: Settings.wallpaper.slideshowFavourites
            onPicked: v => Settings.set("wallpaper", "slideshowFavourites", v)
        }
        SelectRow {
            settingId: "wall.fill"
            label: "Fit mode"; subtext: "How an image fills the screen."
            options: [{ value: "fill", label: "Fill (crop)" }, { value: "fit", label: "Fit" }, { value: "stretch", label: "Stretch" },
                      { value: "centre", label: "Centre" }, { value: "tile", label: "Tile" }]
            current: Settings.wallpaper.fill
            onPicked: v => Settings.set("wallpaper", "fill", v)
        }
    }


    SectionHeader { visible: Settings.wallpaper.favourites.some(p => Wallpapers.images.includes(p)); text: "Favourites" }
    WallpaperGrid { visible: paths.length > 0; paths: Wallpapers.images.filter(p => Wallpapers.isFavourite(p)) }

    SectionHeader { text: Wallpapers.images.length ? "All images (" + Wallpapers.images.length + ")" : "No images in this folder yet" }
    WallpaperGrid { paths: Wallpapers.images }
}
