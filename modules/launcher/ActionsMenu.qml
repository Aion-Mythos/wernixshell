// What you can do with one app or window, as a short list over the panel. It only reports the choice (`picked`); the
// panel builds the list and does the work.
import QtQuick
import qs.components
import qs.services

CutShape {
    id: menu
    property var actions: []            // [{ icon, text, hint, run() }]
    property int current: 0
    property real maxHeight: 400
    signal picked(int index)

    width: 340
    height: Math.min(maxHeight, list.count * 40 + 16)
    fill: Qt.alpha(Theme.surfaceHigh, 1)          // solid: it lies over the list
    line: Theme.accent
    lineWidth: 2
    topRight: 20; bottomLeft: 20

    MouseArea { anchors.fill: parent }          // a click on the edge does not reach what is behind
    ListView {
        id: list
        anchors { fill: parent; margins: 8 }
        clip: true
        model: menu.actions
        currentIndex: menu.current
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0
        delegate: Rectangle {
            id: entry
            required property var modelData
            required property int index
            readonly property bool on: index === menu.current
            readonly property color ink: on ? Theme.textOnAccent : Theme.text
            width: list.width; height: 40; radius: Theme.radius(8)
            color: on ? Theme.accent : "transparent"
            Icon { id: glyph; x: 10; anchors.verticalCenter: parent.verticalCenter; text: entry.modelData.icon; size: 18; color: entry.ink }
            Label {
                anchors { left: glyph.right; leftMargin: 10; right: hint.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                text: entry.modelData.text; textFormat: Text.PlainText; elide: Text.ElideRight; color: entry.ink
            }
            Label { id: hint; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: entry.modelData.hint ?? ""; color: Qt.alpha(entry.ink, 0.75); font.pixelSize: 11 }
            MouseArea {
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onPositionChanged: menu.current = entry.index
                onClicked: menu.picked(entry.index)
            }
        }
    }
}
