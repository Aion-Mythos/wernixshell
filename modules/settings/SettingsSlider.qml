// A horizontal slider for rows, value 0..1. `moved(v)` fires while dragging or on Left/Right; `released()` fires when
// the pointer is let go or a key press is done: use it to save once instead of on every move. The fill and handle are
// the accent; Tab puts a focus ring on the handle.
import QtQuick
import qs.services

Item {
    id: s
    property real value: 0
    signal moved(real v)
    signal released()
    implicitWidth: 200; implicitHeight: 28
    activeFocusOnTab: true

    readonly property real shown: Math.max(0, Math.min(1, s.value))     // never past the ends, even if `value` is out of range
    Keys.onLeftPressed: { s.moved(Math.max(0, s.shown - 0.05)); s.released(); }
    Keys.onRightPressed: { s.moved(Math.min(1, s.shown + 0.05)); s.released(); }
    Keys.onDownPressed: { s.moved(Math.max(0, s.shown - 0.05)); s.released(); }
    Keys.onUpPressed: { s.moved(Math.min(1, s.shown + 0.05)); s.released(); }

    Rectangle { id: track; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                height: 4; radius: 2; color: Theme.c("outlineVariant") }
    Rectangle { anchors { left: track.left; verticalCenter: track.verticalCenter }
                width: Math.max(0, (track.width - handle.width) * s.shown + handle.width / 2); height: 4; radius: 2; color: Theme.accent }
    Rectangle {
        id: handle
        width: 20; height: 20; radius: 10
        anchors.verticalCenter: track.verticalCenter
        x: (track.width - width) * s.shown
        color: Theme.accent
        border { width: 3; color: SettingsState.cardFill }
        scale: drag.pressed ? 1.1 : 1
        Behavior on scale { NumberAnimation { duration: Theme.dur(100) } }
    }
    Rectangle {                                   // focus ring
        visible: s.activeFocus
        anchors.centerIn: handle; width: 28; height: 28; radius: 14
        color: "transparent"; border { width: 2; color: Theme.accent }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        // Position of the pointer (0..1) along the track.
        function update(mouse) { s.moved(Math.max(0, Math.min(1, (mouse.x - handle.width / 2) / (width - handle.width)))); }
        onPressed: mouse => update(mouse)
        onReleased: s.released()
        onPositionChanged: mouse => { if (pressed) update(mouse); }
    }
}
