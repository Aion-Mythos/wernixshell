// A button in the Packages window. With `hold`, it must be held down (for actions that are hard to undo).
import QtQuick
import qs.components
import qs.services

Item {
    id: button
    property string label: ""
    property bool hold: false
    signal done()
    implicitWidth: text.implicitWidth + 28; implicitHeight: 32
    opacity: enabled ? 1 : 0.4
    activeFocusOnTab: true
    Keys.onPressed: event => {
        if (hold) { event.accepted = fill.key(event, true); return; }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) { event.accepted = true; done(); }
    }
    Keys.onReleased: event => { if (hold) event.accepted = fill.key(event, false); }
    onActiveFocusChanged: if (!activeFocus) fill.keyDown = false

    CutShape { anchors.fill: parent; topLeft: 8; bottomRight: 8; fill: hover.hovered || button.activeFocus ? Theme.surfaceHigh : Theme.surfaceTop }
    HoldFill { id: fill; visible: button.hold && progress > 0; held: button.hold && tap.pressed; fill: Theme.accent; topLeft: 8; bottomRight: 8; onDone: button.done() }
    Label { id: text; anchors.centerIn: parent; text: button.label }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: if (!button.hold) button.done() }
}
