// A row with a title and a text field. `accepted(text)` fires on Enter or when the field loses focus.
import QtQuick
import qs.components
import qs.modules.settings

ConnectedRect {
    id: row
    property string label
    property string subtext
    property alias text: box.text
    signal accepted(string text)
    signal entered(string text)          // only on Enter

    width: parent?.width ?? 400
    height: Math.max(52, labels.implicitHeight + 20)

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32 - box.width - 12; title: row.label; subtext: row.subtext; resettable: row.canReset; onReset: row.resetSetting() }
    TextBox {
        id: box
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        width: Math.min(240, row.width * 0.4)
        onAccepted: t => row.accepted(t)
        onEntered: t => row.entered(t)
    }
}
