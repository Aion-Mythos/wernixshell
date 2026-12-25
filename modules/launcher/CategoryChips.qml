// The category filter of "All apps": "All" plus one chip per category that has apps, wrapping onto more lines.
import QtQuick
import qs.components
import qs.services

Flow {
    id: chips
    property var categories: []         // category names without "All"
    property string current: "All"
    signal picked(string category)
    spacing: 4

    Repeater {
        model: ["All", ...chips.categories]
        Rectangle {
            id: chip
            required property string modelData
            readonly property bool on: modelData === chips.current
            width: chipLabel.implicitWidth + 20; height: 30; radius: Theme.radius(8)
            color: on ? Theme.secondaryContainer : hover.hovered ? Theme.surfaceHigh : Theme.surface
            Label { id: chipLabel; anchors.centerIn: parent; text: chip.modelData
                    color: chip.on ? Theme.textOnSecondaryContainer : Theme.textDim }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: chips.picked(chip.modelData) }
        }
    }
}
