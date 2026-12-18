// A row with a title, an optional subtitle and an on/off switch. Clicking anywhere on it flips the switch.
import QtQuick
import qs.components
import qs.modules.settings

ConnectedRect {
    id: row
    property string text
    property string subtext
    property bool checked: false
    signal toggled(bool value)

    width: parent?.width ?? 400
    height: Math.max(52, labels.implicitHeight + 20)
    interactive: true
    onClicked: toggled(!checked)

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32 - 46 - 12; title: row.text; subtext: row.subtext; resettable: row.canReset; onReset: row.resetSetting() }
    SettingsSwitch {
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        checked: row.checked
    }
}
