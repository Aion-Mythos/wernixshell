// A widget tile: a big rounded shape in one tone with a glass edge (a faint light rim and a soft top sheen), like the
// tiles on a phone home screen. `tone` is the fill, `ink` the text colour that reads well on it. Content goes inside.
import QtQuick
import qs.services

Rectangle {
    id: tile
    property color tone: Theme.surface
    property color ink: Theme.text
    property real glass: 0.82                       // 1 = solid, lower = more see-through
    property int pad: 16
    default property alias content: inner.data
    radius: Theme.radius(30)
    color: Qt.alpha(tone, glass * Theme.opacity)
    border { width: 1; color: Qt.alpha(Theme.text, 0.10) }          // the glass rim

    Rectangle {                                    // the sheen: light at the top fading out
        anchors { fill: parent; margins: 1 }
        radius: parent.radius - 1
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Theme.text, 0.07) }
            GradientStop { position: 0.45; color: "transparent" }
        }
    }
    Item { id: inner; x: tile.pad; y: tile.pad; width: tile.width - tile.pad * 2; height: tile.height - tile.pad * 2 }
}
