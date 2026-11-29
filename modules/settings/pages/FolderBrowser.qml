// Pick the wallpaper folder: go up, go into a folder, then "Use this folder".
import QtQuick
import Qt.labs.folderlistmodel
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Choose a folder"

    property string where: Wallpapers.dir           // the folder being looked at

    FolderListModel {
        id: listing
        folder: "file://" + page.where
        showFiles: false                            // folders only
        showDotAndDotDot: false
        showHidden: false
        sortField: FolderListModel.Name
    }

    SectionHeader { text: page.where }
    RowGroup {
        ActionRow { label: "Use this folder"; subtext: "Wallpapers come from " + page.where; buttonText: "Use"; accent: true
                    onActivated: { Settings.set("wallpaper", "dir", page.where); SettingsState.popPage(); } }
        ActionRow { visible: page.where !== "/"; label: "Go up"; subtext: "To the parent folder."; buttonText: "Up"
                    onActivated: page.where = page.where.replace(/\/[^\/]+\/?$/, "") || "/" }
    }

    SectionHeader { text: "Folders here" }
    RowGroup {
        Repeater {
            model: listing
            ConnectedRect {
                id: dir
                required property string fileName
                required property string filePath
                width: parent.width; height: 52
                interactive: true
                onClicked: page.where = dir.filePath
                Row {
                    x: 16; height: parent.height; spacing: 12
                    Icon { anchors.verticalCenter: parent.verticalCenter; text: "folder"; color: Theme.accent }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: dir.fileName }
                }
                Icon { anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: "chevron_right"; color: Theme.textDim }
            }
        }
        InfoRow { visible: listing.count === 0; label: "No folders here"; subtext: "Use this folder, or go up." }
    }
}
