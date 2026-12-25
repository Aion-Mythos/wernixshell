// One event from your calendar files in the list of the Today view.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: row
    required property var modelData          // see services/Calendars
    property bool current: false             // the keyboard is on it
    property int day                         // the day the list shows: its name is left out
    readonly property color dim: current ? Theme.textOnAccent : Theme.textDim
    implicitHeight: 36
    radius: Theme.radius(8)
    color: current ? Theme.accent : "transparent"
    Icon { id: mark; x: 8; anchors.verticalCenter: parent.verticalCenter; size: 18; text: "event"; color: row.dim }
    Label { anchors { left: mark.right; leftMargin: 10; right: due.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            elide: Text.ElideRight; text: row.modelData.title; textFormat: Text.PlainText; font.pixelSize: 15; color: row.current ? Theme.textOnAccent : Theme.text }
    Label { id: due; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            width: Math.min(implicitWidth, row.width / 2); elide: Text.ElideRight
            text: Calendars.when(row.modelData, row.day); textFormat: Text.PlainText; font.pixelSize: 12; color: row.dim }
}
