// One group of the bar: its children in a row, or in a column when the bar is vertical. The islands and notch styles
// join it to the screen edge, and dock draws it as a capsule. In the other styles the background is BarBacking.
import QtQuick
import qs.config
import qs.services

Item {
    id: island
    default property alias content: grid.data
    property int padding: 6
    property alias spacing: grid.spacing
    readonly property bool vertical: Theme.barVertical
    readonly property string style: Settings.bar.style
    readonly property bool joined: style === "islands" || style === "notch"
    readonly property int thickness: joined ? 36 : 32
    property alias first: shape.first       // the group at the left or top end of the bar
    property alias last: shape.last         // the group at the right or bottom end
    width: vertical ? thickness : grid.implicitWidth + padding * 2
    height: vertical ? grid.implicitHeight + padding * 2 : thickness

    Rectangle {
        visible: island.style === "dock"
        anchors.fill: parent
        radius: Theme.radius(16)
        color: Qt.alpha(Theme.background, 0.85 * Theme.opacity)
        border { width: 1; color: Qt.alpha(Theme.text, 0.10) }                  // the glass rim
        Rectangle {                                                            // the sheen: light at the top, fading out
            anchors { fill: parent; margins: 1 }
            radius: parent.radius - 1
            gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(Theme.text, 0.07) } GradientStop { position: 0.6; color: "transparent" } }
        }
    }
    NotchShape {
        id: shape
        visible: island.joined
        anchors.centerIn: parent
        length: island.vertical ? island.height : island.width
        depth: island.thickness
    }
    Grid {
        id: grid
        anchors.centerIn: parent
        rows: island.vertical ? -1 : 1; columns: island.vertical ? 1 : -1
        horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    }
}
