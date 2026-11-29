// Pick wallpapers from anywhere: browse folders, then click a file to copy it into your wallpaper folder.
// SettingsState.pickKind decides what is shown: "video" (live wallpapers) or "image".
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    readonly property bool video: SettingsState.pickKind === "video"
    title: video ? "Add live wallpapers" : "Add wallpapers"

    property string where: Paths.home + (video ? "/Videos" : "/Pictures")      // the folder being looked at
    property var added: []                                                      // names copied in this visit

    FolderListModel { id: dirs; folder: "file://" + page.where; showFiles: false; showDotAndDotDot: false; showHidden: false; sortField: FolderListModel.Name }
    FolderListModel {
        id: files
        folder: "file://" + page.where
        showDirs: false; showHidden: false; sortField: FolderListModel.Name
        nameFilters: page.video ? ["*.mp4", "*.webm", "*.mkv"] : ["*.jpg", "*.jpeg", "*.png", "*.webp"]
    }
    function addFile(path, name) {
        Wallpapers.add([path]);
        added = [...added, path];
        Toasts.show("check_circle", "Added", name + " is in your wallpaper folder");
    }
    function addAll() { const all = Array.from({ length: files.count }, (_, i) => files.get(i, "filePath")); Wallpapers.add(all); added = [...added, ...all]; }

    SectionHeader { text: page.where }
    RowGroup {
        ActionRow { visible: files.count > 0; label: "Add all " + files.count + " here"; subtext: "Copy every " + (page.video ? "video" : "image") + " in this folder."
                    buttonText: "Add all"; accent: true; onActivated: page.addAll() }
        ActionRow { visible: page.where !== "/"; label: "Go up"; subtext: "To the parent folder."; buttonText: "Up"
                    onActivated: page.where = page.where.replace(/\/[^\/]+\/?$/, "") || "/" }
        ActionRow { label: "Home folder"; subtext: Paths.home; buttonText: "Home"; onActivated: page.where = Paths.home }
    }

    SectionHeader { text: "Folders" }
    RowGroup {
        Repeater {
            model: dirs
            ConnectedRect {
                id: dir
                required property string fileName
                required property string filePath
                width: parent.width; height: 52
                interactive: true
                onClicked: page.where = dir.filePath
                Row { x: 16; height: parent.height; spacing: 12
                    Icon { anchors.verticalCenter: parent.verticalCenter; text: "folder"; color: Theme.accent }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: dir.fileName } }
                Icon { anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: "chevron_right"; color: Theme.textDim }
            }
        }
        InfoRow { visible: dirs.count === 0; label: "No folders here" }
    }

    SectionHeader { text: page.video ? "Videos here (" + files.count + ")" : "Images here (" + files.count + ")" }
    RowGroup {
        Repeater {
            model: files
            ConnectedRect {
                id: file
                required property string fileName
                required property string filePath
                required property real fileSize
                readonly property bool done: page.added.includes(filePath) || Wallpapers.files.some(f => f.split("/").pop() === fileName)
                width: parent.width; height: 52
                interactive: !done
                onClicked: page.addFile(file.filePath, file.fileName)
                Row { x: 16; height: parent.height; spacing: 12; width: parent.width - 120
                    Icon { anchors.verticalCenter: parent.verticalCenter; text: page.video ? "movie" : "image"; color: Theme.accent }
                    Label { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 40; elide: Text.ElideMiddle; text: file.fileName } }
                Label { anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                        text: file.done ? "In your folder" : (file.fileSize / 1048576).toFixed(file.fileSize > 10485760 ? 0 : 1) + " MB  +"
                        color: file.done ? Theme.accent : Theme.textDim; font.pixelSize: 13 }
            }
        }
        InfoRow { visible: files.count === 0; label: "Nothing to add here"; subtext: "Open another folder." }
    }
}
