// The source filters under the search field: All, Apps, Files... A pill row like the Settings sidebar's selected item:
// the picked one is the "selected" surface, the others are plain text. Tab cycles through them.
import QtQuick
import qs.components
import qs.services

Item {
    id: bar
    property var filters: []                   // [{ id, name }]
    property string current: "all"
    signal picked(string id)
    height: 40

    Row {
        x: 14; anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Repeater {
            model: bar.filters
            Rectangle {
                id: chip
                required property var modelData
                readonly property bool on: modelData.id === bar.current
                height: 28; width: name.implicitWidth + 24; radius: height / 2
                color: on ? Theme.secondaryContainer : Qt.alpha(Theme.text, tap.pressed ? 0.10 : hover.hovered ? 0.06 : 0)
                Behavior on color { ColorAnimation { duration: Theme.dur(110) } }
                Label { id: name; anchors.centerIn: parent; text: chip.modelData.name; font.pixelSize: 13; font.weight: chip.on ? Font.DemiBold : Font.Normal
                        color: chip.on ? Theme.text : Theme.textDim }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { id: tap; onTapped: bar.picked(chip.modelData.id) }
            }
        }
    }
}
