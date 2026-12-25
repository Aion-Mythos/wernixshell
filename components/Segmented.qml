// Choice blocks joined into one strip, the chosen one solid accent. `options` = [{ value, label }]; `current` = the
// selected value. Tab focuses a block, Enter or Space picks it.
import QtQuick
import qs.services

Row {
    id: seg
    property var options: []
    property var current
    signal picked(var value)
    spacing: 2
    Repeater {
        model: seg.options
        Item {
            id: block
            required property var modelData
            required property int index
            readonly property bool on: modelData.value === seg.current
            width: lbl.implicitWidth + 26; height: 32
            activeFocusOnTab: true
            Keys.onReturnPressed: seg.picked(modelData.value)
            Keys.onSpacePressed: seg.picked(modelData.value)
            CutShape {
                anchors.fill: parent
                topLeft: block.index === 0 ? 8 : 0
                bottomRight: block.index === seg.options.length - 1 ? 8 : 0
                fill: block.on ? Theme.accent : Theme.surfaceTop
            }
            Rectangle { visible: hover.hovered && !block.on; anchors.fill: parent; anchors.margins: 6; color: Qt.alpha(Theme.text, 0.08) }
            Rectangle { visible: block.activeFocus; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 4 } height: 2
                        color: block.on ? Theme.textOnAccent : Theme.accent }
            Label { id: lbl; anchors.centerIn: parent; text: block.modelData.label; color: block.on ? Theme.textOnAccent : Theme.text }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            MouseArea { anchors.fill: parent; onClicked: seg.picked(block.modelData.value) }
        }
    }
}
