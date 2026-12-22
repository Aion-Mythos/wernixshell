// The category filter: "All" plus one pill per category that has apps, styled like the Settings sidebar's selected item
// (the picked one is the "selected" surface, the others are plain text). Wraps onto more lines if needed.
import QtQuick
import qs.components
import qs.services

Flow {
    id: chips
    property var categories: []         // category names without "All"
    property string current: "All"
    signal picked(string category)
    spacing: 4
    topPadding: 6; bottomPadding: 4

    Repeater {
        model: ["All", ...chips.categories]
        Rectangle {
            id: chip
            required property string modelData
            readonly property bool on: modelData === chips.current
            width: chipLabel.implicitWidth + 24; height: 28; radius: height / 2
            color: on ? Theme.secondaryContainer : Qt.alpha(Theme.text, tap.pressed ? 0.10 : hover.hovered ? 0.06 : 0)
            Behavior on color { ColorAnimation { duration: Theme.dur(110) } }
            Label { id: chipLabel; anchors.centerIn: parent; text: chip.modelData; font.pixelSize: 13; font.weight: chip.on ? Font.DemiBold : Font.Normal
                    color: chip.on ? Theme.text : Theme.textDim }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { id: tap; onTapped: chips.picked(chip.modelData) }
        }
    }
}
