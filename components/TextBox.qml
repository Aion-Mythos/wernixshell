// Single-line text input. `accepted(text)` fires on Enter or when focus leaves.
import QtQuick
import qs.services

Rectangle {
    id: box
    property alias text: input.text
    property bool secret: false           // true = show dots (passwords)
    signal accepted(string text)
    function focusInput() { input.forceActiveFocus(); }   // focus the field itself, not the wrapper
    implicitWidth: 260; implicitHeight: 32; radius: Theme.radius(8)
    color: Theme.surfaceHigh
    border { width: input.activeFocus ? 1 : 0; color: Theme.accent }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text; font.family: Theme.font; font.pixelSize: 13
        clip: true
        echoMode: box.secret ? TextInput.Password : TextInput.Normal
        selectionColor: Theme.accent
        onAccepted: box.accepted(text)
        onActiveFocusChanged: if (!activeFocus) box.accepted(text)
    }
}
