// The category filter: "All" plus one chip per category that has apps. Wraps onto more lines if needed.
import QtQuick
import qs.components
import qs.services

Flow {
    id: chips
    property var categories: []         // category names without "All"
    property string current: "All"
    signal picked(string category)
    spacing: 6

    Repeater {
        model: ["All", ...chips.categories]
        Rectangle {
            required property string modelData
            readonly property bool on: modelData === chips.current
            width: chipLabel.implicitWidth + 20; height: 26; radius: Theme.radius(13)
            color: on ? Theme.accent : Theme.surfaceHigh
            Behavior on color { ColorAnimation { duration: Theme.dur(90) } }
            Label { id: chipLabel; anchors.centerIn: parent; text: parent.modelData; font.pixelSize: 12; color: parent.on ? Theme.onAccent : Theme.text }
            MouseArea { anchors.fill: parent; onClicked: chips.picked(parent.modelData) }
        }
    }
}
