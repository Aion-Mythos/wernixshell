// The search line of Quick: a magnifier, the text with its blinking cursor, and at the right a tiny chip for the active
// prefix mode (Command, Web, Emoji) and, while file results show, how long the search took. It reports every key to the
// island first, which decides what arrows, Tab, Enter and Esc do.
import QtQuick
import qs.components
import qs.services

Item {
    id: field
    property alias text: input.text
    property alias cursorPosition: input.cursorPosition
    property string placeholder: "Search"
    property string mode: ""                   // the chip: "Command", "Web", "Emoji", "Open with" or ""
    property string hint: ""                   // the tiny search-time text
    signal keyPressed(var event)

    height: 50
    function focusInput() { input.forceActiveFocus(); }
    function clear() { input.text = ""; }

    Icon { id: glass; x: 18; anchors.verticalCenter: parent.verticalCenter; text: "search"; size: 20; color: Theme.textDim }
    TextInput {
        id: input
        anchors { left: glass.right; leftMargin: 12; right: extras.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        focus: true
        color: Theme.text
        selectionColor: Theme.accent; selectedTextColor: Theme.textOnAccent
        font.family: Theme.font; font.pixelSize: 15
        clip: true
        cursorVisible: activeFocus
        Keys.onPressed: e => field.keyPressed(e)
        Text { visible: !input.text; text: field.placeholder; color: Theme.textDim; font: input.font; elide: Text.ElideRight; width: parent.width }
    }
    Row {
        id: extras
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: 8
        opacity: field.mode !== "" || field.hint !== "" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(120) } }
        Label {
            visible: field.hint !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: field.hint; color: Theme.textDim; font.pixelSize: 11; opacity: 0.75
        }
        Rectangle {
            visible: field.mode !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: chipLabel.implicitWidth + 16; height: 22; radius: height / 2
            color: Qt.alpha(Theme.accent, 0.16)
            Label { id: chipLabel; anchors.centerIn: parent; text: field.mode; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.accent }
        }
    }
}
