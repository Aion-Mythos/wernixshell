// The action menu of one Quick result (the → key or a right click): Open, Open containing folder, Copy path... The first
// three actions also have their own shortcut (Enter, Ctrl+Enter, Alt+Enter), shown at the right. It only reports the choice.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: menu
    property var actions: []                   // [{ id, label, icon }]
    property int hot: 0                        // the entry the keyboard is on
    signal picked(string id)
    readonly property var shortcuts: ["Enter", "Ctrl+Enter", "Alt+Enter"]

    width: 330
    height: col.implicitHeight + 12
    radius: Theme.radius(12)
    color: SettingsState.popoverFill
    border { width: 1; color: Theme.outline }

    Column {
        id: col
        anchors { fill: parent; margins: 6 }
        Repeater {
            model: menu.actions
            Rectangle {
                id: entry
                required property var modelData
                required property int index
                width: col.width; height: 36; radius: Theme.radius(8)
                color: menu.hot === index || hover.hovered ? Qt.alpha(Theme.text, 0.08) : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.dur(90) } }
                Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; text: entry.modelData.icon; size: 18; color: Theme.textDim }
                Label { x: 38; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 38 - hintLabel.width - 18; text: entry.modelData.label; elide: Text.ElideRight; font.pixelSize: 13 }
                Label { id: hintLabel; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        text: menu.shortcuts[entry.index] ?? ""; color: Theme.textDim; font.pixelSize: 11 }
                HoverHandler { id: hover; onHoveredChanged: if (hovered) menu.hot = entry.index }
                TapHandler { onTapped: menu.picked(entry.modelData.id) }
            }
        }
    }
}
