// A row with a title and a button on the right. `accent: true` makes it the primary action (use it once per view);
// `destructive: true` draws the button text in the error colour.
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

ConnectedRect {
    id: row
    property string label
    property string subtext
    property string buttonText
    property bool accent: false
    property bool destructive: false
    property bool hold: false
    signal activated()

    width: parent?.width ?? 400
    height: Math.max(52, labels.implicitHeight + 20)

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32 - button.width - 12; title: row.label; subtext: row.subtext }
    SettingsButton {
        id: button
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        text: row.buttonText
        hold: row.hold
        kind: row.accent ? "primary" : row.destructive ? "destructive" : "normal"
        onClicked: row.activated()
    }
}
