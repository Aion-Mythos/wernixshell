// A row with a title and a  -  value  +  control for a whole number.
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
    height: Math.max(52, labels.implicitHeight + 20)

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32 - 130; title: row.label; subtext: row.subtext; resettable: row.canReset; onReset: row.resetSetting() }
    Row {
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 4
        Repeater {
            model: [-1, 0, 1]
            Item {
                id: part
                required property int modelData
                width: modelData === 0 ? 44 : 32; height: 32
                function step() { if (modelData !== 0) row.moved(Math.max(row.from, Math.min(row.to, row.value + modelData * row.stepSize))); }
                activeFocusOnTab: modelData !== 0
                Keys.onReturnPressed: step()
                Keys.onSpacePressed: step()
                Rectangle {
                    anchors.fill: parent; radius: Theme.radius(8)
                    visible: part.modelData !== 0
                    color: Qt.alpha(Theme.text, tap.pressed ? 0.16 : hover.hovered ? 0.10 : 0.05)
                    border { width: 1; color: Theme.outline }
                    opacity: (part.modelData < 0 ? row.value > row.from : row.value < row.to) ? 1 : 0.4
                    Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
                    Icon { anchors.centerIn: parent; text: part.modelData < 0 ? "remove" : "add"; size: 18 }
                }
                FocusRing { active: part.activeFocus; inset: -2; radius: Theme.radius(10) }
                HoverHandler { id: hover; enabled: part.modelData !== 0 }
                TapHandler { id: tap; enabled: part.modelData !== 0; onTapped: part.step() }
                Label { anchors.centerIn: parent; visible: part.modelData === 0; text: row.value + row.suffix; font.pixelSize: 14 }
            }
        }
    }
}
