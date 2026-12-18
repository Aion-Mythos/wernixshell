// Wizard step 1: hello.
import QtQuick
import qs.components
import qs.services

Item {
    Column {
        anchors.centerIn: parent
        spacing: 22
        WernixMark { anchors.horizontalCenter: parent.horizontalCenter; size: 120; spinning: true }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Welcome to Wernix"; font.pixelSize: 32; font.weight: Font.DemiBold }
        Label { anchors.horizontalCenter: parent.horizontalCenter; width: 460; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: "Four quick choices: theme, wallpaper, clock and bar. It takes a minute, and everything can be changed later in Settings."
                color: Theme.textDim; font.pixelSize: 15 }
    }
}
