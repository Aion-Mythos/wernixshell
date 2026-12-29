// One category of the settings home: the names of its pages at the left, the chosen page beside them.
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

Item {
    id: view
    property var group: null          // { name, icon, pages: [file] }

    Column {
        id: names
        x: 12; y: 16; width: 220
        spacing: 2
        Label { x: 12; bottomPadding: 10; text: view.group?.name ?? ""; font.pixelSize: 15; font.weight: Font.Bold; width: parent.width - 12; wrapMode: Text.Wrap }
        Repeater {
            model: view.group?.pages ?? []
            Rectangle {
                id: entry
                required property var modelData
                readonly property var page: SettingsIndex.pageOf(modelData)
                readonly property bool current: SettingsIndex.pages[SettingsState.page].file === modelData
                width: names.width; height: 40
                radius: Theme.radius(8)
                color: current ? Theme.accent : hover.hovered ? Theme.surfaceHigh : "transparent"
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: page.name
                Keys.onReturnPressed: SettingsState.show(entry.modelData)
                Keys.onSpacePressed: SettingsState.show(entry.modelData)
                Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; text: entry.page.icon; size: 20; color: entry.current ? Theme.textOnAccent : Theme.textDim }
                Label { x: 42; width: parent.width - 50; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight
                        text: entry.page.name; color: entry.current ? Theme.textOnAccent : Theme.text }
                FocusRing { active: entry.activeFocus }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: SettingsState.show(entry.modelData) }
            }
        }
    }
    Item {
        anchors { left: names.right; leftMargin: 8; right: parent.right; top: parent.top; bottom: parent.bottom }
        clip: true
        PageHost { anchors.fill: parent }
    }
}
