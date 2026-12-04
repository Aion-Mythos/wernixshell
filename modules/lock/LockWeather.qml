// Weather card: icon, temperature, the sky in words and the place. Uses the shell's Weather service; hidden until it
// has data (the Settings preview shows made-up values).
import QtQuick
import qs.components
import qs.config
import qs.services

LockTile {
    id: card
    property bool preview: false
    visible: Settings.lock.widgetWeather && (preview || Weather.ready)
    width: 260; height: 120; radius: 30; tintAmount: 0.16

    Icon { id: glyph; x: 22; anchors.verticalCenter: parent.verticalCenter; text: card.preview ? "partly_cloudy_day" : Weather.sky.icon; size: 46; color: Theme.accent }
    Column {
        anchors { left: glyph.right; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        Label { text: card.preview ? "18°" : Weather.fmt(Weather.temperature); font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 36 }
        Label { width: parent.width; elide: Text.ElideRight; color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 13
                text: card.preview ? "Partly cloudy" : Weather.sky.text + (Weather.place !== "" ? "  ·  " + Weather.place : "") }
    }
}
