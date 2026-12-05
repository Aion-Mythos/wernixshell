// The search field of Quick: a magnifier, the text, and on the right the active filter (when one is picked) or the Esc hint.
// It reports every key to the panel first, which decides what arrows, Tab and Enter do.
import QtQuick
import qs.components
import qs.services

Item {
    id: field
    property alias text: input.text
    property string placeholder: "Search apps, files, settings and more"
    property string filterName: ""             // the picked filter, shown as a small pill ("Files")
    property alias cursorPosition: input.cursorPosition
    signal keyPressed(var event)

    height: 56
    function focusInput() { input.forceActiveFocus(); }
    function clear() { input.text = ""; }

    Icon { id: glass; x: 20; anchors.verticalCenter: parent.verticalCenter; text: "search"; size: 22; color: Theme.textDim }
    TextInput {
        id: input
        anchors { left: glass.right; leftMargin: 12; right: tag.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        focus: true
        color: Theme.text
        selectionColor: Theme.accent; selectedTextColor: Theme.onAccent
        font.family: Theme.font; font.pixelSize: 17
        clip: true
        Keys.onPressed: e => field.keyPressed(e)
        Text { visible: !input.text; text: field.placeholder; color: Theme.textDim; font: input.font; elide: Text.ElideRight; width: parent.width }
    }
    Rectangle {
        id: tag
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        width: tagLabel.implicitWidth + 20; height: 24; radius: height / 2
        color: field.filterName !== "" ? Theme.secondaryContainer : "transparent"
        opacity: field.filterName !== "" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(120) } }
        Label { id: tagLabel; anchors.centerIn: parent; text: field.filterName; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.text }
    }
}
