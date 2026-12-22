// You: a round picture (~/.face if there is one) with a button to change it, your name, the desktop and the uptime.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.services

Item {
    id: root
    Item {
        id: picture
        width: 88; height: 88
        anchors.verticalCenter: parent.verticalCenter
        ClippingRectangle { anchors.fill: parent; radius: 44; color: Theme.surfaceHigh
            Image { id: face; anchors.fill: parent; source: "file://" + Paths.home + "/.face#" + DashboardState.faceVersion; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(256, 256); asynchronous: true; cache: false; visible: status === Image.Ready }
            Icon { anchors.centerIn: parent; text: "person"; size: 46; color: Theme.textDim; visible: face.status !== Image.Ready } }
        Rectangle {     // the button that opens the picture chooser
            width: 30; height: 30; radius: 15; x: 60; y: 60
            color: Theme.accent; border { width: 2; color: Theme.background }
            Icon { anchors.centerIn: parent; text: "add_a_photo"; size: 16; color: Theme.textOnAccent }
            TapHandler { onTapped: DashboardState.picking = true }
        }
    }
    Column {
        anchors { left: picture.right; leftMargin: 22; right: parent.right; verticalCenter: parent.verticalCenter }
        Label { width: parent.width; elide: Text.ElideRight; text: Quickshell.env("USER"); font.family: Theme.fontSerif; font.pixelSize: 34 }
        Label { width: parent.width; elide: Text.ElideRight; text: Quickshell.env("XDG_CURRENT_DESKTOP") || "Wayland"; color: Theme.textDim; font.family: Theme.fontMono; font.pixelSize: 12 }
        Label { width: parent.width; elide: Text.ElideRight; text: "up " + SystemStats.uptime; color: Theme.textDim; font.family: Theme.fontMono; font.pixelSize: 12 }
    }
}
