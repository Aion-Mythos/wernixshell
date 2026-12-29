// The header of the Today drawer: the names of its two views as large titles, the one you see in full ink.
import QtQuick
import qs.components
import qs.services

Item {
    id: bar
    implicitHeight: 48
    Row {
        id: names
        height: parent.height; spacing: 28
        Repeater {
            model: ["Today", "Work"]
            Label {
                id: name
                required property string modelData
                required property int index
                height: names.height
                text: modelData; font.family: Theme.fontTitle; font.pixelSize: 28
                color: TodayState.view === index ? Theme.text : Qt.alpha(Theme.textDim, over.hovered ? 1 : 0.55)
                Behavior on color { ColorAnimation { duration: Theme.dur(150); easing.type: Theme.ease } }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { margin: 10; onTapped: TodayState.view = name.index }
            }
        }
    }
}
