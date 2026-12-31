// After a window went to a zone: the other windows of the workspace, in the place of the next free zone. Choose one to put
// it there; Esc, the button or a click beside it leaves the rest as it is.
import QtQuick
import Quickshell
import qs.components
import qs.modules.windows
import qs.services
import "../../utils/Snap.js" as Logic

CutShape {
    id: panel
    property bool live: false
    readonly property var windows: OpenWindows.all.filter(w => SnapState.offered.includes(w.address)).sort((a, b) => SnapState.offered.indexOf(a.address) - SnapState.offered.indexOf(b.address))
    readonly property string zone: Logic.zones[SnapState.free[0]]?.label ?? ""
    property int selected: 0
    readonly property var layout: Logic.grid(Math.max(1, windows.length), Math.max(100, view.width), Math.max(60, view.height))
    onSelectedChanged: view.reveal()
    onWindowsChanged: selected = Math.max(0, Math.min(selected, windows.length - 1))

    function reset() { selected = 0; rest = null; }
    property var rest: null                      // as in the picker: only a pointer that moves selects
    function point(index, where) {
        if (rest === null) rest = where;
        if (Math.abs(where.x - rest.x) + Math.abs(where.y - rest.y) < 4) return;
        rest = where;
        selected = index;
    }

    fill: Theme.panel
    topLeft: 28; bottomRight: 28
    Accessible.role: Accessible.List
    Accessible.name: "Windows for: " + zone
    Keys.onPressed: event => {
        const key = event.key;
        const by = key === Qt.Key_Right || key === Qt.Key_Tab ? 1 : key === Qt.Key_Left || key === Qt.Key_Backtab ? -1 : 0;
        const rows = key === Qt.Key_Down ? layout.columns : key === Qt.Key_Up ? -layout.columns : 0;
        if (key === Qt.Key_Escape) SnapState.open = false;
        else if (by !== 0) selected = (selected + by + windows.length) % Math.max(1, windows.length);
        else if (rows !== 0) { if (windows[selected + rows]) selected += rows; }
        else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) { if (!event.isAutoRepeat && windows[selected]) SnapState.fill(windows[selected].address); }
        else return;
        event.accepted = true;
    }
    MouseArea { anchors.fill: parent }

    Label {
        id: heading
        anchors { left: parent.left; leftMargin: 28; right: skip.left; rightMargin: 12; verticalCenter: skip.verticalCenter }
        text: panel.zone + ": choose a window"; font.family: Theme.fontTitle; font.pixelSize: 18; elide: Text.ElideRight
    }
    Rectangle {
        id: skip
        anchors { right: parent.right; rightMargin: 20; top: parent.top; topMargin: 18 }
        width: words.implicitWidth + 28; height: 30
        color: over.containsMouse ? Theme.surfaceTop : Theme.surfaceHigh
        Accessible.role: Accessible.Button
        Accessible.name: "Leave it empty"
        Accessible.onPressAction: SnapState.open = false
        Label { id: words; anchors.centerIn: parent; text: "Skip" }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: SnapState.open = false }
    }
    Flickable {
        id: view
        x: 20; y: skip.y + skip.height + 14
        width: panel.width - 40; height: panel.height - y - 20
        contentWidth: width; contentHeight: Math.max(height, panel.layout.height)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        function reveal() {
            if (!panel.layout.scrolls) { contentY = 0; return; }
            const step = panel.layout.picture + 56, top = Math.floor(panel.selected / panel.layout.columns) * step;
            contentY = Math.max(0, Math.min(contentHeight - height, Math.max(top + step - 12 - height, Math.min(top, contentY))));
        }
        Grid {
            id: grid
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round((view.contentHeight - panel.layout.height) / 2)
            columns: panel.layout.columns; spacing: 12
            Repeater {
                model: ScriptModel { values: panel.windows; objectProp: "address" }
                WindowTile {
                    required property var modelData
                    required property int index
                    toplevel: modelData.toplevel
                    width: panel.layout.width; pictureHeight: panel.layout.picture
                    selected: index === panel.selected
                    shown: grid.y + y + height > view.contentY && grid.y + y < view.contentY + view.height
                    live: panel.live && shown
                    onChosen: SnapState.fill(modelData.address)
                    onCloseAsked: OpenWindows.close(modelData.address)
                    onPointed: where => panel.point(index, where)
                }
            }
        }
    }
}
