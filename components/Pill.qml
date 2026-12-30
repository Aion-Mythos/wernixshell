// A rounded background chip that wraps its children and sizes itself to them.
import QtQuick
import qs.services

Rectangle {
    id: pill
    default property alias content: row.data   // children declared inside Pill go into the Row
    property int padding: 10
    property color ink: Theme.text          // the wash under the pointer
    property bool flat: false               // no background of its own (inside an island)
    readonly property alias hovered: hover.hovered
    signal clicked()
    signal wheel(var event)   // forwarded scroll event
    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: 26
    radius: Theme.radius(height / 2)
    color: flat ? "transparent" : Theme.surface

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
    }

    // A faint wash while the mouse is over the pill.
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Qt.alpha(pill.ink, hover.hovered ? 0.1 : 0)
        Behavior on color { ColorAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
    }
    HoverHandler { id: hover }

    // Lives outside the Row (Rows forbid anchored children), covers the whole pill.
    MouseArea {
        anchors.fill: parent
        onClicked: parent.clicked()
        onWheel: wheel => { parent.wheel(wheel); wheel.accepted = false; }      // on to a WheelHandler of the pill, if it has one
    }
}
