// Synced lyrics that follow the song: the line being sung is larger and in the middle; the others are dim. Press a line to go there.
import QtQuick
import qs.components
import qs.services

Item {
    id: view
    property var lines: []
    property int current: -1             // the line being sung; -1 before the first one
    property bool loading: false
    signal picked(real time)

    ListView {
        id: list
        anchors.fill: parent
        clip: true
        interactive: false
        model: view.lines
        currentIndex: Math.max(0, view.current)
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: height / 2 - 20; preferredHighlightEnd: height / 2 + 20
        highlightMoveDuration: Theme.dur(350)
        delegate: Label {
            required property var modelData
            required property int index
            readonly property bool sung: index === view.current
            readonly property int away: Math.abs(index - Math.max(0, view.current))
            width: list.width; wrapMode: Text.Wrap; textFormat: Text.PlainText
            topPadding: 4; bottomPadding: 4
            text: modelData.text === "" ? "♪" : modelData.text
            font.pixelSize: sung ? 22 : 18
            font.weight: sung ? Font.DemiBold : Font.Normal
            color: sung ? Theme.accent : Theme.textDim
            opacity: sung ? 1 : away < 2 ? 0.85 : away < 4 ? 0.55 : 0.35
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: view.picked(modelData.time) }
            Behavior on opacity { NumberAnimation { duration: Theme.dur(200); easing.type: Theme.ease } }
        }
    }
    Label { y: 12; visible: view.loading; text: "Looking for lyrics…"; color: Theme.textDim; font.pixelSize: 15 }
}
