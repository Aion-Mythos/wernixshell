// The slider of a settings row, value 0..1: the shared bar, plus the keyboard. `moved(v)` fires while dragging or on the
// arrow keys; `released()` fires when the pointer is let go or a key press is done: use it to save once.
import QtQuick
import qs.components
import qs.services

Slider {
    id: s
    implicitHeight: 28
    activeFocusOnTab: true

    function step(d) { s.moved(Math.max(0, Math.min(1, s.shown + d))); s.released(); }
    Keys.onLeftPressed: step(-0.05)
    Keys.onRightPressed: step(0.05)
    Keys.onDownPressed: step(-0.05)
    Keys.onUpPressed: step(0.05)

    Rectangle { visible: s.activeFocus; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 2; color: Theme.accent }
}
