// The time as a honeycomb: the hour on a solid hexagon, the minutes (the seconds run round them), and the date under both.
// 440 px high at scale 1.
import QtQuick
import qs.components
import qs.modules.dashboard
import qs.services

Item {
    id: clock
    property date date: new Date()
    property color ink: Theme.text
    property color accentColor: Theme.accent
    property string fontFamily: "auto"
    property bool is12: false
    property bool showSeconds: false
    property bool showDate: true
    readonly property string family: fontFamily === "auto" ? Theme.fontTitle : fontFamily
    readonly property real cell: 250
    readonly property real step: cell * 0.866 + 12
    implicitWidth: step + cell * 0.866; implicitHeight: showDate ? cell * 1.75 + 10 : cell

    Hex {
        size: clock.cell; fill: clock.accentColor
        Label { anchors.centerIn: parent; text: clock.is12 ? Qt.formatTime(clock.date, "h AP").split(" ")[0] : Qt.formatTime(clock.date, "HH")
                color: Theme.textOnAccent; font.family: clock.family; font.pixelSize: 124 }
    }
    Hex {
        x: clock.step; size: clock.cell; fill: Theme.surfaceHigh
        Label { anchors.centerIn: parent; text: Qt.formatTime(clock.date, "mm"); color: clock.ink; font.family: clock.family; font.pixelSize: 124 }
        HexRing { visible: clock.showSeconds; anchors.centerIn: parent; size: clock.cell - lineWidth; lineWidth: 7; value: clock.date.getSeconds() / 60 }
    }
    Hex {
        visible: clock.showDate
        x: clock.step / 2; y: clock.cell * 0.75 + 10; size: clock.cell; fill: Theme.surfaceHigh
        Column {
            anchors.centerIn: parent
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "dddd"); color: Theme.textDim; font.pixelSize: 22 }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "d"); color: clock.accentColor; font.family: clock.family; font.pixelSize: 80 }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "MMMM"); color: clock.ink; font.pixelSize: 22 }
        }
    }
}
