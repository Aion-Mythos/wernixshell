// A square button of the taskbar; what stands in it is its child.
import QtQuick
import qs.components
import qs.services

Item {
    id: root
    property string name
    property bool active: false
    signal clicked()

    width: 40; height: 40
    Accessible.role: Accessible.Button
    Accessible.name: name
    Accessible.onPressAction: clicked()

    CutShape { anchors.fill: parent; topLeft: 12; bottomRight: 12; fill: over.containsMouse || root.active ? Theme.surfaceHigh : "transparent" }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
