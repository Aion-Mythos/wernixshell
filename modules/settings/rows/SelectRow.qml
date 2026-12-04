// A tile with a title and a drop-down button. The menu itself is drawn by the window (SettingsMenu), so it can
// never be cut off by the scrolling page.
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

    width: parent?.width ?? 400
    height: Math.max(56, labels.implicitHeight + 24)

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32 - button.width - 12; title: row.label; subtext: row.subtext; resettable: row.canReset; onReset: row.resetSetting() }

    Rectangle {
        id: button
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        // As wide as its text, but never more than 55% of the row (long device names are shortened with "...").
        width: Math.min(Math.max(110, value.implicitWidth + chevron.width + 36), row.width * 0.55); height: 34; radius: Theme.radius(17)
        color: SettingsState.menu && SettingsState.menu.owner === button ? Theme.accent : Theme.surfaceHigh
        Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
        Label { id: value; x: 14; anchors.verticalCenter: parent.verticalCenter; text: row.currentLabel
                width: Math.min(implicitWidth, button.width - chevron.width - 36); elide: Text.ElideRight
                color: parent.color === Theme.accent ? Theme.onAccent : Theme.text; font.pixelSize: 13 }
        Icon { id: chevron; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
               text: "expand_more"; size: 18; color: value.color }
        HoverHandler { id: hover }
        TapHandler { onTapped: row.open() }
        Rectangle { anchors.fill: parent; radius: parent.radius; color: Qt.alpha(Theme.text, hover.hovered ? 0.08 : 0)
                    Behavior on color { ColorAnimation { duration: Theme.dur(120) } } }
    }
}
