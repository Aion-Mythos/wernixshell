// Digital clock: big light hours and minutes with a dim colon, and the date under it. Sized for a 1920 x 1080 screen;
// the lock screen scales it. Every clock in this folder takes the same properties (see LockClock.qml).
import QtQuick
import qs.components
import qs.services

Column {
    id: clock
    property date date: new Date()
    property color ink: Theme.text
    property color accentColor: Theme.accent
    property string fontFamily: "auto"
    property bool is12: false
    property bool showSeconds: false
    property bool showDate: true
    readonly property string family: fontFamily === "auto" ? Theme.fontClock : fontFamily

    spacing: 6
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6
        Label { id: hh; text: clock.is12 ? Qt.formatTime(clock.date, "h AP").split(" ")[0] : Qt.formatTime(clock.date, "HH")
                font.family: clock.family; font.weight: Font.Light; font.pixelSize: 220; color: clock.ink }
        Label { text: ":"; anchors.verticalCenter: hh.verticalCenter; anchors.verticalCenterOffset: -14
                font.family: clock.family; font.weight: Font.Light; font.pixelSize: 190; color: Qt.alpha(clock.accentColor, 0.9) }
        Label { text: Qt.formatTime(clock.date, "mm"); font.family: clock.family; font.weight: Font.Light; font.pixelSize: 220; color: clock.ink }
        Column {
            anchors.verticalCenter: hh.verticalCenter
            visible: clock.is12 || clock.showSeconds
            Label { visible: clock.showSeconds; text: Qt.formatTime(clock.date, "ss"); font.family: clock.family; font.pixelSize: 44; color: Qt.alpha(clock.ink, 0.55) }
            Label { visible: clock.is12; text: Qt.formatTime(clock.date, "AP"); font.family: Theme.fontSub; font.pixelSize: 34; color: Qt.alpha(clock.ink, 0.7) }
        }
    }
    Label {
        visible: clock.showDate
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDate(clock.date, "dddd, d MMMM"); font.family: Theme.fontSub; font.weight: Font.Medium
        font.pixelSize: 34; font.letterSpacing: 2; color: Qt.alpha(clock.ink, 0.8)
    }
}
