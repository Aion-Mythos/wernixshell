// A small weather widget: icon, temperature, sky and place.
import QtQuick
import qs.components
import qs.services

Tile {
    tone: Theme.c("primaryContainer"); ink: Theme.c("onPrimaryContainer")
    Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Row { spacing: 12
            Icon { anchors.verticalCenter: parent.verticalCenter; text: Weather.ready ? Weather.sky.icon : "cloud_off"; size: 46; color: ink }
            Label { anchors.verticalCenter: parent.verticalCenter; text: Weather.ready ? Weather.fmt(Weather.temperature) : "--"; color: ink
                    font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 38 } }
        Label { text: Weather.ready ? Weather.sky.text : "No weather yet"; color: ink; font.family: Theme.fontSerif; font.italic: true; font.pixelSize: 22 }
        Label { text: Weather.place; color: Qt.alpha(ink, 0.7); font.family: Theme.fontCity; font.weight: Font.DemiBold; font.pixelSize: 12 }
    }
}
