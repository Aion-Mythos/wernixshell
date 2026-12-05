// Lock Screen > Background
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/LockPresets.js" as Presets
import "../../../utils/LockStyles.js" as LockStyles

LockBase {
    id: page
    title: "Background"

    SectionHeader { text: "Background" }
    RowGroup {
        SelectRow {
            settingPath: "lock.bgSource"
            settingId: "lock.bgSource"
            label: "Background"; subtext: "Wallpaper, a picture or a colour."
            options: [{ value: "wallpaper", label: "Desktop wallpaper" }, { value: "image", label: "Own picture" }, { value: "colour", label: "Theme colour" }]
            current: Settings.lock.bgSource
            onPicked: v => page.set("bgSource", v)
        }
        SelectRow {
            settingPath: "lock.bgImage"
            visible: Settings.lock.bgSource === "image"
            settingId: "lock.bgImage"
            label: "Picture"; subtext: "Yours, or one that ships with Wernix."
            options: [{ value: "", label: "None" }].concat(Wallpapers.images.map(f => ({ value: f, label: f.split("/").pop() })), BundledWallpapers.files.map(f => ({ value: f, label: BundledWallpapers.label(f) })))
            current: Settings.lock.bgImage
            onPicked: v => page.set("bgImage", v)
        }
        SliderRow {
            settingPath: "lock.bgBlur"
            settingId: "lock.bgBlur"
            icon: "blur_on"; label: "Blur"
            valueLabel: page.pct(Settings.lock.bgBlur)
            value: Settings.lock.bgBlur
            onMoved: v => page.set("bgBlur", Math.round(v * 20) / 20)
        }
        SliderRow {
            settingPath: "lock.bgDim"
            settingId: "lock.bgDim"
            icon: "brightness_6"; label: "Dim"
            valueLabel: page.pct(Settings.lock.bgDim)
            to: 0.8; value: Settings.lock.bgDim
            onMoved: v => page.set("bgDim", Math.round(v * 20) / 20)
        }
        SliderRow {
            settingPath: "lock.bgGrain"
            settingId: "lock.bgGrain"
            icon: "grain"; label: "Grain"
            valueLabel: page.pct(Settings.lock.bgGrain / 0.3)
            to: 0.3; value: Settings.lock.bgGrain
            onMoved: v => page.set("bgGrain", Math.round(v * 100) / 100)
        }
        ToggleRow {
            settingPath: "lock.mediaArtBackground"
            settingId: "lock.mediaArtBackground"
            text: "Album art as background"; subtext: "While music plays."
            checked: Settings.lock.mediaArtBackground
            onToggled: v => page.set("mediaArtBackground", v)
        }
    }
}
