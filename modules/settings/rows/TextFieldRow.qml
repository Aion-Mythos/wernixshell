// A tile with a title and a text box. `accepted(text)` fires on Enter or when the box loses focus.
import QtQuick
import qs.components
import qs.modules.settings

ConnectedRect {
    id: row
    property string label
    property string subtext
    property alias text: box.text
    signal accepted(string text)

    width: parent?.width ?? 400
    height: Math.max(56, labels.implicitHeight + 24)

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32 - box.width - 12; title: row.label; subtext: row.subtext; resettable: row.canReset; onReset: row.resetSetting() }
    TextBox {
        id: box
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        width: 250
        onAccepted: t => row.accepted(t)
    }
}
