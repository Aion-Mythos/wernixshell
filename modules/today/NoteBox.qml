// A note to yourself. It is saved while you type (services/Planner).
import QtQuick
import qs.components
import qs.services

CutShape {
    fill: Theme.surfaceHigh
    bottomRight: 20
    line: note.activeFocus ? Theme.accent : "transparent"
    Flickable {
        id: page
        anchors { fill: parent; margins: 12 }
        clip: true
        contentHeight: note.height
        boundsBehavior: Flickable.StopAtBounds
        // Keep the line you are writing in view.
        function follow() { const c = note.cursorRectangle; contentY = Math.max(0, Math.min(Math.max(c.y + c.height - height, Math.min(contentY, c.y)), note.height - height)); }
        TextEdit {
            id: note
            width: page.width; height: Math.max(implicitHeight, page.height)
            activeFocusOnTab: true
            // Tab goes on to the next thing instead of into the note.
            Keys.onTabPressed: nextItemInFocusChain(true).forceActiveFocus()
            Keys.onBacktabPressed: nextItemInFocusChain(false).forceActiveFocus()
            color: Theme.text; selectionColor: Theme.accent; selectedTextColor: Theme.textOnAccent
            font.family: Theme.font; font.pixelSize: 13
            wrapMode: TextEdit.Wrap; textFormat: TextEdit.PlainText; selectByMouse: true
            Component.onCompleted: text = Planner.note
            onTextChanged: Planner.setNote(text)
            onCursorRectangleChanged: page.follow()
            Label { visible: note.text === ""; text: "A note to yourself"; color: Theme.textDim }
        }
    }
}
