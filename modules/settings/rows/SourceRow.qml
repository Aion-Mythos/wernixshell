// A Quick source in the list on Settings > Quick > Sources: an icon, its name and what it finds, two small arrows that
// move it up or down (only while it is on) and the on/off switch. Clicking the row flips the switch.
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

ConnectedRect {
    id: row
    property string icon
    property string label
    property string subtext
    property bool checked: false
    property bool canMoveUp: false
    property bool canMoveDown: false
    signal toggled(bool value)
    signal moved(int step)                 // -1 up, +1 down

    width: parent?.width ?? 400
    height: 56
    interactive: true
    onClicked: toggled(!checked)

    Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; text: row.icon; size: 22; color: row.checked ? Theme.text : Theme.textDim }
    RowText { x: 54; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 54 - arrows.width - 46 - 40; title: row.label; subtext: row.subtext }
    Row {
        id: arrows
        visible: row.checked
        anchors { right: parent.right; rightMargin: 76; verticalCenter: parent.verticalCenter }
        spacing: 2
        Repeater {
            model: [{ step: -1, icon: "keyboard_arrow_up" }, { step: 1, icon: "keyboard_arrow_down" }]
            Rectangle {
                id: arrow
                required property var modelData
                readonly property bool allowed: modelData.step < 0 ? row.canMoveUp : row.canMoveDown
                width: 30; height: 30; radius: Theme.radius(8)
                color: Qt.alpha(Theme.text, allowed && tap.pressed ? 0.14 : allowed && hov.hovered ? 0.08 : 0)
                opacity: allowed ? 1 : 0.3
                Icon { anchors.centerIn: parent; text: arrow.modelData.icon; size: 20; color: Theme.textDim }
                HoverHandler { id: hov }
                TapHandler { id: tap; enabled: arrow.allowed; onTapped: row.moved(arrow.modelData.step) }
            }
        }
    }
    SettingsSwitch {
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        checked: row.checked
    }
}
