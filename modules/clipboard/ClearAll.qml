// "Clear all" at the right of the clipboard drawer's title. It needs a second press before it empties the history.
import QtQuick
import qs.components
import qs.services

CutShape {
    id: wipe
    property bool confirming: false
    visible: ClipboardHistory.entries.length > 0
    width: 160; height: 36; topRight: 12
    fill: confirming ? Theme.error : hover.hovered ? Theme.surfaceTop : Theme.surfaceHigh
    Label { anchors.centerIn: parent; color: wipe.confirming ? Theme.background : Theme.text
            text: wipe.confirming ? "Press again to clear" : "Clear all" }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler {
        onTapped: {
            if (wipe.confirming) { ClipboardHistory.wipe(); wipe.confirming = false; }
            else { wipe.confirming = true; reset.restart(); }
        }
    }
    Timer { id: reset; interval: 3000; onTriggered: wipe.confirming = false }
    Connections { target: ClipboardState; function onOpenChanged() { wipe.confirming = false; } }
}
