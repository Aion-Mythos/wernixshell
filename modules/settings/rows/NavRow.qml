// A tile that opens a sub-page: an icon badge, a title, an explanation and a chevron.
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

ConnectedRect {
    id: row
    property string icon
    property string label
    property string subtext
    property string page                 // e.g. "pages/Wallpapers.qml"

    width: parent?.width ?? 400
    height: 66
    interactive: true
    onClicked: SettingsState.pushPage(page)

    Row {
        anchors { fill: parent; leftMargin: 14 }
        spacing: 14
        Rectangle {
            width: 40; height: 40; radius: 20; anchors.verticalCenter: parent.verticalCenter
            color: Theme.secondaryContainer
            Icon { anchors.centerIn: parent; text: row.icon; size: 22; color: Theme.onSecondaryContainer }
        }
        RowText { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 40 - 14 - 50; title: row.label; subtext: row.subtext }
    }
    Icon { anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: "chevron_right"; color: Theme.textDim }
}
