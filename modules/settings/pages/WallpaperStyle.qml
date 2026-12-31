// Wallpaper & style: the current wallpaper, and sub-pages for the desktop clock, the dock, the bar and animations.
// Each row writes with Settings.set(group, key, value), which saves to shell.json.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/Layout.js" as Layout

PageBase {
    title: "Wallpaper & style"

    RowGroup {
        SelectRow {
            settingPath: "shell.layout"
            settingId: "shell.layout"
            label: "Layout"; subtext: Layout.list.find(l => l.value === current)?.note ?? ""
            options: Layout.list
            current: Settings.shell.layout
            onPicked: v => Settings.set("shell", "layout", v)
        }
        ToggleRow {
            settingPath: "snap.drag"
            settingId: "snap.drag"
            text: "Snap windows by dragging"; subtext: "Drag a floating window to a side, a corner or the top of the screen. Needs a line in hyprland.lua, see docs/hyprland.md."
            checked: Settings.snap.drag
            onToggled: v => Settings.set("snap", "drag", v)
        }
        SelectRow {
            visible: Theme.beginner
            settingPath: "beginner.taskbarSize"
            settingId: "beginner.taskbarSize"
            label: "Taskbar size"
            options: [{ value: 40, label: "Small" }, { value: 48, label: "Medium" }, { value: 56, label: "Large" }]
            current: Settings.beginner.taskbarSize
            onPicked: v => Settings.set("beginner", "taskbarSize", v)
        }
        ToggleRow {
            visible: Theme.beginner
            settingPath: "beginner.centred"
            settingId: "beginner.centred"
            text: "Centre taskbar icons"; subtext: "Start and apps in the middle of the taskbar."
            checked: Settings.beginner.centred
            onToggled: v => Settings.set("beginner", "centred", v)
        }
        ToggleRow {      // the same setting as the one on the Bar page, which this layout does not show
            visible: Theme.beginner
            settingPath: "bar.wallpaper"
            settingId: "beginner.wallpaper"
            text: "Wallpaper button"; subtext: "On the taskbar: click to choose one, scroll for the next, right click for a random one."
            checked: Settings.bar.wallpaper
            onToggled: v => Settings.set("bar", "wallpaper", v)
        }
        ToggleRow {      // the same setting as the one on the Dock page, which this layout does not show
            visible: Theme.beginner
            settingPath: "dock.previews"
            settingId: "beginner.previews"
            text: "Window previews"; subtext: "Point at an open app on the taskbar to see its windows. Click one to go to it, middle click to close it."
            checked: Settings.dock.previews
            onToggled: v => Settings.set("dock", "previews", v)
        }
        ToggleRow {      // also on the Dock page, as above
            visible: Theme.beginner
            settingPath: "dock.badges"
            settingId: "beginner.badges"
            text: "Unread badges"; subtext: "The number of unread notifications on an app's icon, on the taskbar and in the Start menu."
            checked: Settings.dock.badges
            onToggled: v => Settings.set("dock", "badges", v)
        }
    }

    Rectangle {       // the current wallpaper
        width: parent.width; height: 240; color: Theme.surface
        Image {
            anchors.fill: parent
            visible: !Wallpapers.isVideo(Wallpapers.current) && Wallpapers.current !== ""
            source: visible ? Paths.url(Wallpapers.current) : ""
            sourceSize: Qt.size(800, 400)                   // decode small: this is only a preview
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Icon { anchors.centerIn: parent; visible: Wallpapers.isVideo(Wallpapers.current); text: "movie"; size: 44; color: Theme.textDim }
        CutCorners { size: 40 }
        Rectangle {      // its file name, on a block so it reads on any picture
            anchors { right: parent.right; bottom: parent.bottom }
            width: Math.min(name.implicitWidth, parent.width - 80) + 24; height: 28
            visible: Wallpapers.current !== ""
            color: Theme.accent
            Label { id: name; x: 12; width: parent.width - 24; height: parent.height; elide: Text.ElideMiddle
                    text: Wallpapers.current.split("/").pop(); color: Theme.textOnAccent; font.pixelSize: 12 }
        }
    }

    RowGroup {
        NavRow { label: "Wallpapers"; subtext: "Pictures and videos"; page: "pages/Wallpapers.qml" }
        NavRow { label: "Desktop"; subtext: "Clock, player, visualiser"; page: "pages/DesktopPage.qml" }
        NavRow { visible: !Theme.beginner; label: "Dock"; subtext: "When it shows, size, pinned apps"; page: "pages/DockPage.qml" }
        NavRow { visible: !Theme.beginner; label: "Bar"; subtext: "Style, size"; page: "pages/BarPage.qml" }
        NavRow { label: "Animations"; subtext: "Motion and speed"; page: "pages/AnimationsPage.qml" }
    }
}
