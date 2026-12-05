// A row with a title and the current choice (dim text and a small arrow) on the right. Clicking anywhere on the row
// opens the menu. The menu itself is drawn by the window (SettingsMenu), so it can never be cut off by the scrolling page.
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

ConnectedRect {
    id: row
    property string label
    property string subtext
    property var options: []          // [{ value, label }]
    property var current              // the selected value
    signal picked(var value)

    function open() { SettingsState.openMenu(button, row.options, row.current, v => row.picked(v)); }
    readonly property string currentLabel: options.find(o => o.value === current)?.label ?? ""
    readonly property bool menuOpen: SettingsState.menu !== null && SettingsState.menu.owner === button

    width: parent?.width ?? 400
    height: Math.max(52, labels.implicitHeight + 20)
    interactive: true
    onClicked: row.open()

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32 - button.width - 12; title: row.label; subtext: row.subtext; resettable: row.canReset; onReset: row.resetSetting() }

    Item {
        id: button
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        // As wide as its text, but never more than 50% of the row (long device names are shortened with "...").
        width: Math.min(value.implicitWidth + chevron.width + 6, row.width * 0.5); height: 28
        Label { id: value; anchors.verticalCenter: parent.verticalCenter; text: row.currentLabel
                width: Math.min(implicitWidth, button.width - chevron.width - 6); elide: Text.ElideRight
                color: row.menuOpen || row.hovered ? Theme.text : Theme.textDim; font.pixelSize: 14 }
        Icon { id: chevron; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
               text: "expand_more"; size: 20; color: value.color }
    }
}
