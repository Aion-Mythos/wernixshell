// One group of the bar: its children in a row, or in a column when the bar is vertical. The islands and dock styles
// draw it as a capsule, and notch joins it to the screen edge. In the other styles the background is BarBacking.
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
    readonly property int thickness: style === "notch" ? 36 : 32
    readonly property color fill: Qt.alpha(Theme.background, 0.85 * Theme.opacity)
    readonly property color rim: Qt.alpha(Theme.text, 0.10)                     // the glass rim, like the dashboard
    width: vertical ? thickness : grid.implicitWidth + padding * 2
    height: vertical ? grid.implicitHeight + padding * 2 : thickness

    Rectangle {
        visible: island.style === "islands" || island.style === "dock"
        anchors.fill: parent
        radius: Theme.radius(16)
        color: island.fill
        border { width: 1; color: island.rim }
        Rectangle {                                                            // the sheen: light at the top, fading out
            anchors { fill: parent; margins: 1 }
            radius: parent.radius - 1
            gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(Theme.text, 0.07) } GradientStop { position: 0.6; color: "transparent" } }
        }
    }
    NotchShape {
        visible: island.style === "notch"
        anchors.centerIn: parent
        length: island.vertical ? island.height : island.width
        depth: island.thickness
        fill: island.fill; rim: island.rim
    }
    Grid {
        id: grid
        anchors.centerIn: parent
        rows: island.vertical ? -1 : 1; columns: island.vertical ? 1 : -1
        horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    }
}
