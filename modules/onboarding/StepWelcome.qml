// Wizard step 1: hello.
import QtQuick
import qs.components
import qs.services

Item {
    Column {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(parent.width, 480)
        spacing: 22
        WernixMark { size: 120; spinning: true }
        Label { width: parent.width; wrapMode: Text.WordWrap; text: "Welcome to Wernix"; font.family: Theme.fontTitle; font.pixelSize: 44 }
        Label { width: parent.width; wrapMode: Text.WordWrap
                text: "A few quick choices: layout, colours, wallpaper and clock. It takes a minute, and everything can be changed later in Settings."
                color: Theme.textDim; font.pixelSize: 15 }
    }
}
