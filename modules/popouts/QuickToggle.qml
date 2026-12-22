// A square-ish on/off tile for the quick settings panel: icon and name, filled with the accent when on.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: tile
    property string icon
    property string text
    property bool active: false
    signal clicked()

    height: 56
    radius: Theme.radius(16)
    color: active ? Theme.accent : Theme.surfaceHigh
    Behavior on color { ColorAnimation { duration: Theme.dur(120) } }

    Row {
        anchors { fill: parent; leftMargin: 14; rightMargin: 10 }
        spacing: 10
        Icon { anchors.verticalCenter: parent.verticalCenter; text: tile.icon; size: 22; color: tile.active ? Theme.textOnAccent : Theme.text }
        Label { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32; text: tile.text; elide: Text.ElideRight
                color: tile.active ? Theme.textOnAccent : Theme.text; font.pixelSize: 13 }
    }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: Qt.alpha(Theme.text, hover.hovered ? 0.08 : 0) }
    HoverHandler { id: hover }
    TapHandler { onTapped: tile.clicked() }
}
