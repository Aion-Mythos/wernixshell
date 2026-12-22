// How full something is: its name and percentage over a slim bar, with an optional line of detail below.
import QtQuick
import qs.components
import qs.services

Column {
    id: stat
    property string icon
    property string name
    property string detail
    property real value: 0                  // 0..1
    property color colour: Theme.accent     // the filled part (the warning colour takes over above 90%)
    property real shown: value              // animated copy of value
    Behavior on shown { NumberAnimation { duration: Theme.dur(400); easing.type: Easing.OutCubic } }
    spacing: 8
    Item {
        width: parent.width; height: 22
        Icon { id: mark; anchors.verticalCenter: parent.verticalCenter; text: stat.icon; size: 18; color: stat.colour }
        Label { anchors { left: mark.right; leftMargin: 8; verticalCenter: parent.verticalCenter } text: stat.name; font.family: Theme.fontCity; font.weight: Font.DemiBold; font.pixelSize: 14 }
        Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Math.round(stat.value * 100) + "%"; font.family: Theme.fontData; font.pixelSize: 14 }
    }
    Rectangle {
        width: parent.width; height: 6; radius: 3; color: Qt.alpha(Theme.text, 0.12)
        Rectangle { width: parent.width * Math.max(0, Math.min(1, stat.shown)); height: parent.height; radius: 3; color: stat.shown > 0.9 ? Theme.error : stat.colour }
    }
    Label { visible: stat.detail !== ""; text: stat.detail; color: Theme.textDim; font.family: Theme.fontMono; font.pixelSize: 12 }
}
