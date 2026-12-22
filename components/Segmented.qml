// A row of choice buttons. `options` = [{ value, label }]; `current` = the selected value.
import QtQuick
import qs.services

Row {
    id: seg
    property var options: []
    property var current
    signal picked(var value)
    spacing: 4
    Repeater {
        model: seg.options
        Rectangle {
            required property var modelData
            readonly property bool on: modelData.value === seg.current
            width: lbl.implicitWidth + 24; height: 30; radius: Theme.radius(8)
            color: on ? Theme.accent : Theme.surfaceHigh
            Label { id: lbl; anchors.centerIn: parent; text: modelData.label; color: on ? Theme.textOnAccent : Theme.text }
            MouseArea { anchors.fill: parent; onClicked: seg.picked(modelData.value) }
        }
    }
}
