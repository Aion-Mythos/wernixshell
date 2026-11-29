// A tile with a title and a button on the right. `accent: true` makes the button the main action.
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
    signal activated()

    width: parent?.width ?? 400
    height: Math.max(56, labels.implicitHeight + 24)

    RowText { id: labels; x: 16; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32 - button.width - 12; title: row.label; subtext: row.subtext }
    Pill {
        id: button
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        implicitHeight: 34
        color: row.accent ? Theme.accent : Theme.surfaceHigh
        Label { text: row.buttonText; color: row.accent ? Theme.onAccent : Theme.text; font.pixelSize: 13 }
        onClicked: row.activated()
    }
}
