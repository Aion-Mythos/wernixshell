// The search line of Quick: a magnifying glass, the text you type and, while results show, an accent line under it; at the right the active prefix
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
    signal keyReleased(var event)
    readonly property bool typing: input.activeFocus

    property bool lined: false
    height: 60
    function focusInput() { input.forceActiveFocus(); }
    function clear() { input.text = ""; }

    Icon { id: glass; anchors.verticalCenter: input.verticalCenter; text: "search"; size: 24; color: Theme.accent }
    TextInput {
        id: input
        anchors { left: glass.right; leftMargin: 14; right: extras.left; rightMargin: 12; top: parent.top; bottom: line.top }
        verticalAlignment: TextInput.AlignVCenter
        focus: true
        color: Theme.text
        selectionColor: Theme.accent; selectedTextColor: Theme.textOnAccent
        font.family: Theme.font; font.pixelSize: 18
        clip: true
        cursorVisible: activeFocus
        Keys.onPressed: e => field.keyPressed(e)
        Keys.onReleased: e => field.keyReleased(e)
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
        CutShape {
            visible: field.mode !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: chipLabel.implicitWidth + 20; height: 28; topRight: 8; bottomLeft: 8
            fill: Theme.surfaceHigh
            Label { id: chipLabel; anchors.centerIn: parent; text: field.mode; color: Theme.accent }
        }
    }
    Rectangle { id: line; anchors.bottom: parent.bottom; width: parent.width; height: 2; color: Theme.accent; visible: field.lined }
}
