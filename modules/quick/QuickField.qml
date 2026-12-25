// The search line of Quick: the text you type, very large, over a thick accent line, and at the right the active prefix
// mode (Command, Web, Emoji) and, while file results show, how long the search took. It reports every key to the tongue
// first, which decides what arrows, Tab, Enter and Esc do.
import QtQuick
import qs.components
import qs.services

Item {
    id: field
    property alias text: input.text
    property alias cursorPosition: input.cursorPosition
    property string placeholder: "Search"
    property string mode: ""                   // "Command", "Web", "Emoji", "Open with" or ""
    property string hint: ""                   // the small search-time text
    signal keyPressed(var event)

    height: 76
    function focusInput() { input.forceActiveFocus(); }
    function clear() { input.text = ""; }

    TextInput {
        id: input
        anchors { left: parent.left; right: extras.left; rightMargin: 12; top: parent.top; bottom: line.top }
        verticalAlignment: TextInput.AlignVCenter
        focus: true
        color: Theme.text
        selectionColor: Theme.accent; selectedTextColor: Theme.textOnAccent
        font.family: Theme.fontTitle; font.pixelSize: 28
        clip: true
        cursorVisible: activeFocus
        Keys.onPressed: e => field.keyPressed(e)
        Text { visible: !input.text; anchors.verticalCenter: parent.verticalCenter; width: parent.width; text: field.placeholder; color: Theme.textDim; font: input.font; elide: Text.ElideRight }
    }
    Row {
        id: extras
        anchors { right: parent.right; verticalCenter: input.verticalCenter }
        spacing: 12
        Label {
            visible: field.hint !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: field.hint; color: Theme.textDim; font.pixelSize: 12
        }
        Rectangle {
            visible: field.mode !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: chipLabel.implicitWidth + 20; height: 30; radius: Theme.radius(8)
            color: Theme.surfaceHigh
            Label { id: chipLabel; anchors.centerIn: parent; text: field.mode; color: Theme.accent }
        }
    }
    Rectangle { id: line; anchors.bottom: parent.bottom; width: parent.width; height: 4; color: Theme.accent }
}
