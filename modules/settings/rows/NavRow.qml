// A row that opens a sub-page: a title, an optional subtitle, an optional current value and a chevron. Clicking
// anywhere on it slides the sub-page in from the right.
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

ConnectedRect {
    id: row
    property string label
    property string subtext
    property string value                // the current choice, shown dim before the chevron
    property string page                 // e.g. "pages/Wallpapers.qml"

    width: parent?.width ?? 400
    height: Math.max(52, labels.implicitHeight + 20)
    interactive: true
    onClicked: SettingsState.pushPage(page)

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter
              width: parent.width - 32 - chevron.width - (valueText.visible ? valueText.width + 8 : 0) - 8; title: row.label; subtext: row.subtext }
    Label { id: valueText; visible: row.value !== ""; anchors { right: chevron.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
            width: Math.min(implicitWidth, row.width * 0.3); elide: Text.ElideRight; text: row.value; color: Theme.textDim; font.pixelSize: 14 }
    Icon { id: chevron; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: "chevron_right"; size: 22; color: Theme.textDim }
}
