// Date card: the day of the month big, with the weekday and month beside it.
import QtQuick
import qs.components
import qs.config
import qs.services

LockTile {
    id: card
    property date date: new Date()
    visible: Settings.lock.widgetDate
    width: 220; height: 120; radius: 30; tintAmount: 0.12

    Label { id: day; x: 24; anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDate(card.date, "d")
            font.family: Theme.fontPoster; font.weight: Font.Bold; font.pixelSize: 64; color: Theme.accent }
    Column {
        anchors { left: day.right; leftMargin: 14; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        Label { width: parent.width; elide: Text.ElideRight; text: Qt.formatDate(card.date, "dddd"); font.family: Theme.fontSub; font.weight: Font.Medium; font.pixelSize: 18 }
        Label { width: parent.width; elide: Text.ElideRight; text: Qt.formatDate(card.date, "MMMM yyyy"); color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 13 }
    }
}
