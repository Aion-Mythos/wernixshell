// You: a round picture (~/.face if there is one), your name, and chips for the desktop and uptime.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.services

Tile {
    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 18
        Item { width: 84; height: 84
            ClippingRectangle { anchors.fill: parent; radius: 42; color: Theme.surfaceHigh
                Image { id: face; anchors.fill: parent; source: "file://" + Paths.home + "/.face#" + DashboardState.faceVersion; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(256, 256); asynchronous: true; cache: false; visible: status === Image.Ready }
                Icon { anchors.centerIn: parent; text: "person"; size: 44; color: Theme.textDim; visible: face.status !== Image.Ready } }
            Rectangle {     // the button that opens the picture chooser
                width: 30; height: 30; radius: 15; x: 56; y: 56
                color: Theme.accent; border { width: 2; color: Theme.background }
                Icon { anchors.centerIn: parent; text: "add_a_photo"; size: 16; color: Theme.textOnAccent }
                TapHandler { onTapped: DashboardState.picking = true }
            } }
        Column { anchors.verticalCenter: parent.verticalCenter; spacing: 8
            Label { text: Quickshell.env("USER"); font.family: Theme.fontSerif; font.pixelSize: 34 }
            Row { spacing: 8
                Rectangle { height: 26; width: wm.implicitWidth + 22; radius: 13; color: Theme.c("tertiaryContainer")
                            Label { id: wm; anchors.centerIn: parent; text: Quickshell.env("XDG_CURRENT_DESKTOP") || "Wayland"; color: Theme.c("onTertiaryContainer"); font.family: Theme.fontMono; font.pixelSize: 12 } }
                Rectangle { height: 26; width: up.implicitWidth + 22; radius: 13; color: Theme.surfaceHigh
                            Label { id: up; anchors.centerIn: parent; text: "up " + SystemStats.uptime; font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.textDim } } } }
    }
}
