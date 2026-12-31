// Single-line text input, flat, with a thick accent line under it while it has the keyboard. `accepted(text)` fires on Enter, or when focus leaves after a change, `entered(text)` only on Enter.
import QtQuick
import qs.services

Rectangle {
    id: box
    property alias text: input.text
    property bool secret: false           // true = show dots (passwords)
    property string placeholder: ""
    property bool tabStop: true           // off where the parent does something else with Tab
    signal accepted(string text)
    signal entered(string text)
    signal emptyDelete()                  // the Delete key while there is nothing to delete here
    function focusInput() { input.forceActiveFocus(); }   // focus the field itself, not the wrapper
    implicitWidth: 260; implicitHeight: 32
    color: Theme.surfaceHigh
    Rectangle { visible: input.activeFocus; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 3; color: Theme.accent }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text; font.family: Theme.font; font.pixelSize: 13
        clip: true
        activeFocusOnTab: box.tabStop               // Tab goes on from here as well
        echoMode: box.secret ? TextInput.Password : TextInput.Normal
        selectionColor: Theme.accent
        Keys.onDeletePressed: event => { if (text === "") box.emptyDelete(); else event.accepted = false; }
        property string before: ""           // what was accepted last, or stood here when focus came
        onAccepted: { before = text; box.accepted(text); box.entered(text); }
        onActiveFocusChanged: { if (activeFocus) before = text; else if (text !== before) box.accepted(text); }
        Label { visible: input.text === ""; anchors.verticalCenter: parent.verticalCenter; text: box.placeholder; color: Theme.textDim }
    }
}
