// One clickable line in a popout: an icon (or none), a text and at the right a small note, a solid block when it is the
// chosen one. `action` takes the place of the note while the pointer or the keyboard is on the line: what a click does.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: row
    property string icon
    property string text
    property string note
    property string action
    property bool locked: false              // a small lock before the note
    property bool checked: false
    readonly property bool lit: press.containsMouse || activeFocus
    readonly property color ink: checked ? Theme.textOnAccent : Theme.text
    signal clicked()

    width: parent?.width ?? 240
    height: 40
    radius: Theme.radius(8)
    color: checked ? Theme.accent : Qt.alpha(Theme.text, lit ? 0.1 : 0)
    border { width: activeFocus ? 2 : 0; color: ink }
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: note === "" ? text : text + ", " + note
    Keys.onReturnPressed: row.clicked()
    Keys.onSpacePressed: row.clicked()

    Icon { visible: row.icon !== ""; x: 12; anchors.verticalCenter: parent.verticalCenter; text: row.icon; size: 20; color: row.ink }
    Label { x: row.icon === "" ? 12 : 44; width: side.x - x - 8; anchors.verticalCenter: parent.verticalCenter; text: row.text; textFormat: Text.PlainText; elide: Text.ElideRight
            font.weight: row.checked ? Font.DemiBold : Font.Normal; color: row.ink }
    Row {
        id: side
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 6
        Icon { visible: row.locked; anchors.verticalCenter: parent.verticalCenter; text: "lock"; size: 16; color: row.checked ? row.ink : Theme.textDim }
        Label { visible: text !== ""; anchors.verticalCenter: parent.verticalCenter; text: row.lit && row.action !== "" ? row.action : row.note; font.pixelSize: 12; color: row.checked || row.lit ? row.ink : Theme.textDim }
    }
    MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: row.clicked() }
}
