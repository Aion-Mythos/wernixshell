// One layout in the snap picker: a small picture of the monitor with its zones, its number and its name.
import QtQuick
import qs.components
import qs.services
import "../../utils/Snap.js" as Logic

Item {
    id: card
    property string label: ""
    property var zones: []                       // ids; empty for the way back, which shows `glyph`
    property string glyph: ""
    property int number: 0
    property int selected: -1                    // which zone
    property bool numbered: false                // show the numbers of the zones: the second one is awaited
    property real pictureWidth: 132
    property real pictureHeight: 74
    signal pointed(int zone, point where)
    signal chosen(int zone)

    width: pictureWidth; height: pictureHeight + 30
    opacity: enabled ? 1 : 0.4

    Repeater {
        model: card.zones.length || 1
        Rectangle {
            id: tile
            required property int index
            readonly property var unit: Logic.zones[card.zones[index]]?.unit ?? [0, 0, 1, 1]
            readonly property bool on: card.selected === index
            readonly property int gap: 2
            x: Math.round(unit[0] * (card.pictureWidth + 2 * gap)); y: Math.round(unit[1] * (card.pictureHeight + 2 * gap))
            width: Math.round((unit[0] + unit[2]) * (card.pictureWidth + 2 * gap)) - x - 2 * gap
            height: Math.round((unit[1] + unit[3]) * (card.pictureHeight + 2 * gap)) - y - 2 * gap
            radius: Theme.radius(8)
            color: on ? Theme.accent : Theme.surfaceTop
            border { width: 1; color: on ? Theme.accent : Theme.outline }
            Accessible.role: Accessible.Button
            Accessible.name: card.zones.length ? Logic.zones[card.zones[index]].label + ", layout " + card.label : card.label
            Accessible.selected: on
            Accessible.onPressAction: card.chosen(index)
            Icon { anchors.centerIn: parent; visible: card.glyph !== ""; text: card.glyph; size: 26; color: tile.on ? Theme.textOnAccent : Theme.text }
            Label { anchors.centerIn: parent; visible: card.numbered; text: tile.index + 1; font.pixelSize: 15; font.weight: Font.DemiBold; color: tile.on ? Theme.textOnAccent : Theme.text }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onPositionChanged: event => card.pointed(tile.index, mapToItem(null, event.x, event.y))
                onClicked: card.chosen(tile.index)
            }
        }
    }
    Label {
        y: card.pictureHeight + 8; width: card.width + 14       // into the gap between two
        text: card.number + "  " + card.label
        font.pixelSize: 12; elide: Text.ElideRight
        color: card.selected >= 0 ? Theme.text : Theme.textDim
    }
}
