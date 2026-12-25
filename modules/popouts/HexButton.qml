// A hexagon you can press, with whatever is put in it stacked in its middle. Only the hexagon itself takes the pointer, so
// they can stand in a honeycomb. Tab focuses it, Enter and Space press it.
import QtQuick
import QtQuick.Shapes
import qs.components
import qs.services

Hex {
    id: button
    property string tip                      // what a screen reader says
    property color base: Theme.surfaceHigh
    property color ink: Theme.text
    default property alias content: inside.data
    signal clicked()

    fill: Qt.tint(base, Qt.alpha(ink, press.pressed ? 0.2 : press.containsMouse ? 0.1 : 0))
    containsMode: Shape.FillContains
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: tip
    Accessible.onPressAction: button.clicked()
    Keys.onReturnPressed: button.clicked()
    Keys.onEnterPressed: button.clicked()
    Keys.onSpacePressed: button.clicked()

    Hex { visible: button.activeFocus; anchors.centerIn: parent; size: button.size - 8; fill: "transparent"; line: button.ink; lineWidth: 2 }
    Column { id: inside; anchors.centerIn: parent; width: parent.width; spacing: 2 }
    MouseArea {
        id: press
        anchors.fill: parent
        hoverEnabled: true
        // Not the hexagon itself as the mask: Qt would then take away its own position from the point.
        containmentMask: QtObject { function contains(p: point): bool { return button.contains(p); } }
        onClicked: button.clicked()
    }
}
