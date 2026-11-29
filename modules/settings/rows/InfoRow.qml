// A read-only tile: a title with an explanation, and optionally a value on the right.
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
    height: Math.max(56, labels.implicitHeight + 24)

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32 - (valueText.visible ? valueText.width + 12 : 0); title: row.label; subtext: row.subtext }
    Label { id: valueText; visible: row.value !== ""; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            text: row.value; color: Theme.textDim; font.pixelSize: 13 }
}
