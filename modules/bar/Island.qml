// One floating island of the bar: a rounded capsule that holds its children in a row.
import QtQuick
import qs.config
import qs.services

Rectangle {
    id: island
    default property alias content: row.data
    property int padding: 10
    property alias spacing: row.spacing
    height: 32
    implicitWidth: row.implicitWidth + padding * 2
    // Only the "islands" style draws a capsule per group; the other styles draw one backing for the whole bar (Bar.qml).
    // "tabs" are islands attached to the screen edge (flat on that side); "notch" draws only the centre one.
    property bool centre: false
    property bool forced: false          // draw the capsule whatever the style (the dock)
    readonly property string style: Settings.bar.style
    readonly property bool drawn: forced || style === "islands" || style === "tabs" || (style === "notch" && centre)
    radius: Theme.radius(16)
    readonly property bool tab: style === "tabs"
    bottomLeftRadius: tab && Theme.barAtBottom ? 0 : radius
    bottomRightRadius: tab && Theme.barAtBottom ? 0 : radius
    topLeftRadius: tab && !Theme.barAtBottom ? 0 : radius
    topRightRadius: tab && !Theme.barAtBottom ? 0 : radius
    color: drawn ? Qt.alpha(Theme.background, 0.85 * Theme.opacity) : "transparent"
    border { width: drawn ? 1 : 0; color: Qt.alpha(Theme.text, 0.10) }          // the glass rim, like the dashboard tiles
    Rectangle {                                                                // the sheen: light at the top, fading out
        visible: island.drawn
        anchors { fill: parent; margins: 1 }
        radius: parent.radius - 1
        gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(Theme.text, 0.07) } GradientStop { position: 0.6; color: "transparent" } }
    }
    Row { id: row; anchors.centerIn: parent; spacing: 8 }
}
