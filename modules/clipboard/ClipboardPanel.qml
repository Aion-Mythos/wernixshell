// The clipboard drawer's content: the search field, the list under it and the selected entry large on the right, both as
// high as the drawer. Arrows move the selection, Enter copies and closes, Delete removes (when the search is empty).
import QtQuick
import Quickshell
import qs.components
import qs.services

Item {
    id: panel
    readonly property var current: ClipboardHistory.matching[list.currentIndex] ?? null
    function copyCurrent() { if (current) { ClipboardHistory.copy(current.id); ClipboardState.open = false; } }
    function removeCurrent() { if (current) ClipboardHistory.remove(current.id); }
    function step(d) { list.currentIndex = Math.max(0, Math.min(list.count - 1, list.currentIndex + d)); }

    Keys.onUpPressed: step(-1)
    Keys.onDownPressed: step(1)

    Connections {
        target: ClipboardState
        function onOpenChanged() { if (ClipboardState.open) { search.text = ""; list.currentIndex = 0; search.focusInput(); } }
    }

    // Left: search and the list.
    TextBox {
        id: search
        width: 340; height: 44
        placeholder: "Search copied text and pictures"
        onTextChanged: { ClipboardHistory.query = text; list.currentIndex = 0; }
        onEmptyDelete: panel.removeCurrent()
        onEntered: panel.copyCurrent()                        // Enter; a lost focus does not copy
    }
    Rectangle { y: search.height; width: search.width; height: 4; color: Theme.accent }
    ListView {
        id: list
        y: 60; width: 340
        height: parent.height - y
        clip: true; spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: 0
        model: ScriptModel { values: ClipboardHistory.matching; objectProp: "id" }
        onCountChanged: if (currentIndex >= count) currentIndex = Math.max(0, count - 1)
        delegate: ClipboardRow {
            width: list.width
            selected: ListView.isCurrentItem
            onChosen: list.currentIndex = ClipboardHistory.matching.indexOf(modelData)
        }
    }

    // Right: the selected entry, on its own block.
    CutShape {
        x: 364
        width: parent.width - x; height: parent.height
        fill: Theme.surface
        topRight: 24; bottomRight: 24
        ClipboardPreview {
            anchors { fill: parent; margins: 24 }
            entry: panel.current
            onCopyRequested: panel.copyCurrent()
            onRemoveRequested: panel.removeCurrent()
            emptyText: ClipboardHistory.entries.length === 0 ? "Nothing copied yet." : "Nothing matches \"" + ClipboardHistory.query + "\"."
            emptyHint: ClipboardHistory.entries.length === 0 ? "Copy some text or a picture, and it shows up here." : "Clear the search to see everything."
        }
    }
}
