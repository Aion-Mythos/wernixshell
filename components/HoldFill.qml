// Hold to confirm, for power buttons. While `held` (pointer) or `keyDown` (Enter, Space) it fills the button from the left
// for 700 ms, then emits `done()`. Letting go earlier empties it and nothing happens. Put it first inside the button, so it
// lies under the icon and text, and give it the button's cut corners.
import QtQuick

Item {
    id: hold
    property bool held: false
    property bool keyDown: false
    readonly property bool down: held || keyDown
    property real progress: 0
    property color fill
    property real topLeft: 0
    property real topRight: 0
    property real bottomRight: 0
    property real bottomLeft: 0
    signal done()

    // For a button that has the keyboard itself. True when the key is one that holds it.
    function key(event, pressed) {
        if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter && event.key !== Qt.Key_Space) return false;
        if (!event.isAutoRepeat) keyDown = pressed;
        return true;
    }

    anchors.fill: parent
    onDownChanged: if (down) run.restart(); else { run.stop(); progress = 0; }
    // A fixed time on purpose: Theme.dur is 0 with animations off, and the speed setting must not shorten the hold.
    NumberAnimation { id: run; target: hold; property: "progress"; from: 0; to: 1; duration: 700; onFinished: hold.done() }
    Item {
        width: hold.width * hold.progress; height: hold.height; clip: true
        CutShape { width: hold.width; height: hold.height; fill: hold.fill; line: "transparent"
                   topLeft: hold.topLeft; topRight: hold.topRight; bottomRight: hold.bottomRight; bottomLeft: hold.bottomLeft }
    }
}
