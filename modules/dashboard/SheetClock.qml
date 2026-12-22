// The time in big figures, with the full date under it.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

Column {
    id: root
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property bool twelve: Settings.region.clock === "12"
    Row {
        spacing: 14
        // "h" only counts to 12 when AM/PM is in the same format, so the hour is cut out of "h AP".
        Label { id: time; font.family: Theme.fontClock; font.weight: Font.Medium; font.pixelSize: 96; font.letterSpacing: -4
                text: (root.twelve ? Qt.formatTime(clock.date, "h AP").split(" ")[0] : Qt.formatTime(clock.date, "HH")) + ":" + Qt.formatTime(clock.date, "mm") }
        Label { visible: root.twelve; anchors.baseline: time.baseline; color: Theme.accent; font.family: Theme.fontHeading; font.weight: Font.DemiBold; font.pixelSize: 22
                text: Qt.formatTime(clock.date, "AP") }
    }
    Label { color: Theme.accent; font.family: Theme.fontScript; font.italic: true; font.pixelSize: 22
            text: Qt.formatDate(clock.date, "dddd, d MMMM") }
}
