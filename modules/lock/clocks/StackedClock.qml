// Stacked digital clock: the hours over the minutes, in two colours, with a thin rule and the date. Narrow and tall,
// good at a screen edge.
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

    spacing: -28
    Label { anchors.horizontalCenter: parent.horizontalCenter; text: clock.is12 ? Qt.formatTime(clock.date, "h AP").split(" ")[0] : Qt.formatTime(clock.date, "HH")
            font.family: clock.family; font.weight: Font.Medium; font.pixelSize: 250; color: Qt.alpha(clock.accentColor, 0.95) }
    Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "mm")
            font.family: clock.family; font.weight: Font.Medium; font.pixelSize: 250; color: clock.ink }
    Item { anchors.horizontalCenter: parent.horizontalCenter; width: 120; height: 44
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -2; width: 120; height: 2; color: Qt.alpha(clock.accentColor, 0.7) } }
    Label { visible: clock.showDate; anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "ddd d MMM").toUpperCase() + (clock.is12 ? "  " + Qt.formatTime(clock.date, "AP") : "")
            font.family: Theme.fontSub; font.weight: Font.Medium; font.pixelSize: 26; font.letterSpacing: 6; color: Qt.alpha(clock.ink, 0.75) }
}
