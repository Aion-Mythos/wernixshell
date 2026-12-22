// A single-line text field for rows. `accepted(text)` fires on Enter or when focus leaves. The focus ring is the
// accent outline; `secret` shows dots.
import QtQuick
import qs.services

Rectangle {
    id: box
    property alias text: input.text
    property bool secret: false
    property string placeholder: ""
    signal accepted(string text)
    function focusInput() { input.forceActiveFocus(); }
    implicitWidth: 240; implicitHeight: 34; radius: Theme.radius(8)
    color: Theme.surfaceHigh
    border { width: input.activeFocus ? 2 : 1; color: input.activeFocus ? Theme.accent : Theme.outline }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text; font.family: Theme.font; font.pixelSize: 13
        clip: true
        echoMode: box.secret ? TextInput.Password : TextInput.Normal
        selectionColor: Theme.accent; selectedTextColor: Theme.textOnAccent
        onAccepted: box.accepted(text)
        onActiveFocusChanged: if (!activeFocus) box.accepted(text)
        Text { visible: !input.text && box.placeholder !== ""; text: box.placeholder; color: Theme.textDim; font: input.font }
    }
}
