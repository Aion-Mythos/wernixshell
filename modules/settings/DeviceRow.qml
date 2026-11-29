// A pickable audio device row; highlighted with a filled radio button when it is the default.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: dev
    required property string label
    required property bool isDefault
    signal chosen()

    width: parent.width; height: 38; radius: Theme.radius(10)
    color: isDefault ? Theme.surfaceHigh : "transparent"

    Row {
        anchors { fill: parent; leftMargin: 12 }
        spacing: 10
        Icon {
            text: dev.isDefault ? "radio_button_checked" : "radio_button_unchecked"
            anchors.verticalCenter: parent.verticalCenter
            color: dev.isDefault ? Theme.accent : Theme.textDim
        }
        Label { text: dev.label; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea { anchors.fill: parent; onClicked: dev.chosen() }
}
