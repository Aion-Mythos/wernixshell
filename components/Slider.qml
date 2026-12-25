// Horizontal slider, value 0..1: a thick solid bar with a square end to hold. `moved(v)` fires while dragging; set
// `value` from outside to move it.
import QtQuick
import qs.services

Item {
    id: s
    property real value: 0
    readonly property alias pressed: mouseArea.pressed
    signal moved(real v)
    signal released()                  // the mouse button was let go: use this to save once instead of on every move
    implicitWidth: 200; implicitHeight: 24

    // The bar and handle never go past the ends, even if `value` is out of range (for example volume above 100%).
    readonly property real shown: Math.max(0, Math.min(1, s.value))
    Rectangle { anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter } height: 12; color: Theme.surfaceTop }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: (s.width - end.width) * s.shown; height: 12; color: Theme.accent }
    Rectangle { id: end; width: 8; height: 22; color: Theme.text; anchors.verticalCenter: parent.verticalCenter
                x: (s.width - width) * s.shown }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        // Position of the mouse (0..1) along the bar.
        function update(mouse) { s.moved(Math.max(0, Math.min(1, (mouse.x - end.width / 2) / (width - end.width)))); }
        onPressed: mouse => update(mouse)
        onReleased: s.released()
        onPositionChanged: mouse => { if (pressed) update(mouse); }
    }
}
