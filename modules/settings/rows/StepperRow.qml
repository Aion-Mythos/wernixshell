// A tile with a title and a  -  value  +  control for a whole number.
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

ConnectedRect {
    id: row
    property string label
    property string subtext
    property int value: 0
    property int from: 0
    property int to: 99
    property int stepSize: 1
    property string suffix: ""
    signal moved(int value)

    width: parent?.width ?? 400
    height: Math.max(56, labels.implicitHeight + 24)

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32 - 150; title: row.label; subtext: row.subtext; resettable: row.canReset; onReset: row.resetSetting() }
    Row {
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 6
        Repeater {
            model: [-1, 0, 1]
            Item {
                id: part
                required property int modelData
                width: modelData === 0 ? 52 : 34; height: 34
                Rectangle {
                    anchors.fill: parent; radius: Theme.radius(17)
                    visible: part.modelData !== 0
                    color: hover.hovered ? Theme.accent : Theme.surfaceHigh
                    opacity: (part.modelData < 0 ? row.value > row.from : row.value < row.to) ? 1 : 0.4
                    Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
                    Icon { anchors.centerIn: parent; text: part.modelData < 0 ? "remove" : "add"; size: 18
                           color: hover.hovered ? Theme.onAccent : Theme.text }
                    HoverHandler { id: hover }
                    TapHandler { onTapped: row.moved(Math.max(row.from, Math.min(row.to, row.value + part.modelData * row.stepSize))) }
                }
                Label { anchors.centerIn: parent; visible: part.modelData === 0; text: row.value + row.suffix; font.pixelSize: 14 }
            }
        }
    }
}
