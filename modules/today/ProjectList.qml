// The git projects with a filter field over them. Type to filter, arrows to choose, Enter for a terminal there,
// Ctrl+Enter for its folder.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "../../utils/Work.js" as Read

Item {
    id: box
    readonly property var found: Read.matching(Work.projects, input.text)
    readonly property int busy: Work.projects.filter(p => p.changed || p.ahead).length

    function terminal(project) { if (project) { Work.openTerminal(project); TodayState.open = false; } }
    function folder(project) { if (project) { Quickshell.execDetached(["xdg-open", project.path]); TodayState.open = false; } }
    function move(by) { list.currentIndex = Math.max(0, Math.min(list.count - 1, list.currentIndex + by)); }

    Component.onCompleted: input.forceActiveFocus()

    CutShape {
        id: field
        width: parent.width; height: 48; topRight: 16
        fill: Theme.surfaceHigh
        Rectangle { visible: input.activeFocus; anchors.bottom: parent.bottom; width: parent.width; height: 3; color: Theme.accent }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: input.forceActiveFocus() }
        Icon { id: glass; x: 12; anchors.verticalCenter: parent.verticalCenter; text: "search"; color: Theme.textDim }
        TextInput {
            id: input
            anchors { left: glass.right; leftMargin: 10; right: summary.left; rightMargin: 12; top: parent.top; bottom: parent.bottom }
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.text; font.family: Theme.font; font.pixelSize: 15
            clip: true
            selectionColor: Theme.accent; selectedTextColor: Theme.textOnAccent
            onTextChanged: list.currentIndex = 0
            onAccepted: box.terminal(box.found[list.currentIndex])
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Down) box.move(1);
                else if (e.key === Qt.Key_Up) box.move(-1);
                else if (e.key === Qt.Key_PageDown) box.move(8);
                else if (e.key === Qt.Key_PageUp) box.move(-8);
                else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && e.modifiers & Qt.ControlModifier) box.folder(box.found[list.currentIndex]);
                else return;
                e.accepted = true;
            }
            Label { visible: input.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "Find a project"; font.pixelSize: 15; color: Theme.textDim }
        }
        Label { id: summary; anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter } color: Theme.textDim
                text: Work.projects.length === 0 ? "" : box.busy === 0 ? "All committed and pushed" : box.busy + " with work left" }
    }

    ListView {
        id: list
        y: 56; width: parent.width; height: parent.height - y
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0
        model: ScriptModel { values: box.found; objectProp: "path" }
        delegate: ProjectRow {
            width: list.width
            selected: index === list.currentIndex
            onTerminal: box.terminal(modelData)
            onFolder: box.folder(modelData)
        }
    }
    Label {
        visible: list.count === 0
        y: 72; x: 12; width: parent.width - 24; wrapMode: Text.Wrap; color: Theme.textDim; textFormat: Text.PlainText
        text: !Work.scanned ? "Looking for projects…"
            : Work.projects.length ? "No project or branch contains \"" + input.text.trim() + "\"."
            : "No git projects in " + Settings.work.folders + ". Choose other folders in Settings, Timers & work."
    }
}
