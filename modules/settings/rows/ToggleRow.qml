// A tile with a title, an explanation and an on/off switch. Clicking anywhere on it flips the switch.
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
    height: Math.max(56, labels.implicitHeight + 24)
    interactive: true
    onClicked: toggled(!checked)

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32 - 64; title: row.text; subtext: row.subtext; resettable: row.canReset; onReset: row.resetSetting() }
    Toggle {
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        checked: row.checked
        onToggled: v => row.toggled(v)
    }
}
