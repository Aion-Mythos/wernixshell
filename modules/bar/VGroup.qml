// One group of the vertical bar: a column of widgets, drawn as a capsule when the bar style is islands, tabs or notch.
import QtQuick
import qs.config
import qs.services

Rectangle {
    id: group
    default property alias content: col.data
    readonly property string style: Settings.bar.style
    readonly property bool drawn: style === "islands" || style === "tabs" || style === "notch"
    width: 32
    implicitHeight: col.implicitHeight + 12
    height: implicitHeight
    radius: Theme.radius(16)
    color: drawn ? Qt.alpha(Theme.background, 0.85 * Theme.opacity) : "transparent"
    border { width: drawn ? 1 : 0; color: Qt.alpha(Theme.text, 0.10) }
    Column { id: col; anchors.centerIn: parent; spacing: 8 }
}
