// A dashed box that accepts files dragged in from a file manager. Dropped files go to `dropped(paths)`.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: zone
    property string text: "Drop files here to add them"
    signal dropped(var paths)

    width: parent?.width ?? 400
    height: 74
    radius: Theme.radius(16)
    color: drop.containsDrag ? Qt.alpha(Theme.accent, 0.16) : "transparent"
    border { width: 2; color: drop.containsDrag ? Theme.accent : Theme.outline }
    Behavior on color { ColorAnimation { duration: Theme.dur(120) } }

    Row {
        anchors.centerIn: parent
        spacing: 12
        Icon { anchors.verticalCenter: parent.verticalCenter; text: "upload_file"; size: 26; color: drop.containsDrag ? Theme.accent : Theme.textDim }
        Label { anchors.verticalCenter: parent.verticalCenter; text: zone.text; color: Theme.textDim }
    }
    DropArea {
        id: drop
        anchors.fill: parent
        onDropped: d => {
            // Files arrive as file:// URLs; turn them into plain paths.
            zone.dropped(d.urls.map(u => decodeURIComponent(String(u).replace(/^file:\/\//, ""))));
        }
    }
}
