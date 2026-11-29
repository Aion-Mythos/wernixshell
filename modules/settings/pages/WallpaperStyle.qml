// Wallpaper & style: the current wallpaper, and sub-pages for the desktop clock, the bar and animations.
// Each row writes with Settings.set(group, key, value), which saves to shell.json.
import QtQuick
import Quickshell.Widgets
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Wallpaper & style"

    ClippingRectangle {       // the current wallpaper; rounded corners need a clipping rectangle
        width: parent.width; height: 200; radius: Theme.radius(20); color: Theme.surface
        Image {
            anchors.fill: parent
            visible: !Wallpapers.isVideo(Wallpapers.current) && Wallpapers.current !== ""
            source: visible ? "file://" + Wallpapers.current : ""
            sourceSize: Qt.size(800, 400)                   // decode small: this is only a preview
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Icon { anchors.centerIn: parent; visible: Wallpapers.isVideo(Wallpapers.current); text: "movie"; size: 44; color: Theme.textDim }
        Label { anchors { left: parent.left; bottom: parent.bottom; margins: 14 }
                text: Wallpapers.current.split("/").pop(); font.pixelSize: 12 }
    }

    SectionHeader { text: "Wallpaper" }
    RowGroup {
        NavRow { icon: "wallpaper"; label: "Wallpapers"; subtext: "Images, favourites, slideshow, fit mode, folder"; page: "pages/Wallpapers.qml" }
        NavRow { icon: "motion_photos_on"; label: "Live wallpapers"; subtext: "Videos, speed, pause rules, power use"; page: "pages/LiveWallpapers.qml" }
        ActionRow { settingId: "wall.picker"; label: "Wallpaper picker"; subtext: "The quick picker window."; buttonText: "Open"; onActivated: Wallpapers.pickerOpen = true }
    }

    SectionHeader { text: "Style" }
    RowGroup {
        NavRow { icon: "schedule"; label: "Desktop"; subtext: "Clock position, style, size, colour and font; music visualiser"; page: "pages/DesktopPage.qml" }
        NavRow { icon: "dock_to_bottom"; label: "Bar"; subtext: "Position, style and size"; page: "pages/BarPage.qml" }
        NavRow { icon: "animation"; label: "Animations"; subtext: "Turn motion on or off, and its speed"; page: "pages/AnimationsPage.qml" }
    }
}
