// Date card: the day of the month big, with the weekday and month beside it.
import QtQuick
import qs.components
import qs.config
import qs.services

LockTile {
    id: card
    property date date: new Date()
    visible: Settings.lock.widgetDate
    width: day.implicitWidth + Math.max(name.implicitWidth, month.implicitWidth) + 66; height: 120; solid: true

    Label { id: day; x: 24; anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDate(card.date, "d")
            font.family: Theme.fontTitle; font.pixelSize: 72; color: Theme.textOnAccent }
    Column {
        anchors { left: day.right; leftMargin: 16; verticalCenter: parent.verticalCenter }
        Label { id: name; text: Qt.formatDate(card.date, "dddd"); color: Theme.textOnAccent; font.family: Theme.fontSub; font.weight: Font.Medium; font.pixelSize: 18 }
        Label { id: month; text: Qt.formatDate(card.date, "MMMM yyyy"); color: Theme.textOnAccent; font.family: Theme.fontSub; font.pixelSize: 13 }
    }
}
