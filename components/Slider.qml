// Horizontal slider, value 0..1. `moved(v)` fires while dragging; set `value` from outside to move it.
import QtQuick
import qs.services

Item {
    id: s
    property real value: 0
    signal moved(real v)
    signal released()                  // the mouse button was let go: use this to save once instead of on every move
    implicitWidth: 200; implicitHeight: 24

    Rectangle { id: track; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                height: 6; radius: 3; color: Theme.surfaceHigh }
    // The bar and handle never go past the ends, even if `value` is out of range (for example volume above 100%).
    readonly property real shown: Math.max(0, Math.min(1, s.value))
    Rectangle { anchors { left: track.left; verticalCenter: track.verticalCenter }
                width: track.width * s.shown; height: 6; radius: 3; color: Theme.accent }
    Rectangle { width: 16; height: 16; radius: 8; color: Theme.text; anchors.verticalCenter: track.verticalCenter
                x: (track.width - width) * s.shown }

    MouseArea {
        anchors.fill: parent
        // Position of the mouse (0..1) along the track.
        function update(mouse) { s.moved(Math.max(0, Math.min(1, (mouse.x - 8) / (width - 16)))); }
        onPressed: mouse => update(mouse)
        onReleased: s.released()
        onPositionChanged: mouse => { if (pressed) update(mouse); }
    }
}
