// A read-only row: a title with an optional subtitle, and optionally a value on the right.
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

ConnectedRect {
    id: row
    property string label
    property string subtext
    property string value

    width: parent?.width ?? 400
    height: Math.max(52, labels.implicitHeight + 20)

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32 - (valueText.visible ? Math.min(valueText.implicitWidth, parent.width * 0.5) + 12 : 0); title: row.label; subtext: row.subtext }
    Label { id: valueText; visible: row.value !== ""; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            width: Math.min(implicitWidth, parent.width * 0.5); elide: Text.ElideRight; horizontalAlignment: Text.AlignRight
            text: row.value; color: Theme.textDim; font.pixelSize: 14 }
}
