// One tile of the settings home: an icon, the category's name and what is in it.
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

Rectangle {
    id: tile
    property string icon
    property string name
    property string about
    signal clicked()

    height: 92
    radius: Theme.radius(8)
    color: hover.hovered ? Theme.surfaceHigh : Theme.surface
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: name
    Keys.onReturnPressed: tile.clicked()
    Keys.onSpacePressed: tile.clicked()

    Icon { id: glyph; x: 18; anchors.verticalCenter: parent.verticalCenter; text: tile.icon; size: 30; color: Theme.accent }
    Column {
        anchors { left: glyph.right; leftMargin: 16; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 2
        Label { width: parent.width; text: tile.name; font.pixelSize: 15; font.weight: Font.Bold; wrapMode: Text.Wrap }
        Label { width: parent.width; text: tile.about; color: Theme.textDim; font.pixelSize: 12; elide: Text.ElideRight }
    }
    FocusRing { active: tile.activeFocus }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: tile.clicked() }
}
