// The busiest programs, as many as fit. Your own can be asked to close: press End, then press again to confirm. With the
// keyboard, Tab goes to the list, the arrows choose and Enter or Delete is End.
import QtQuick
import Quickshell
import qs.components
import qs.services

Item {
    id: box
    property string asking: ""               // the program whose End waits for the second press
    function end(program) {
        if (asking !== program.name) { asking = program.name; calm.restart(); return; }
        asking = "";
        Work.end(program);
    }
    Timer { id: calm; interval: 4000; onTriggered: box.asking = "" }

    Label { height: 28; text: "Busiest programs"; font.pixelSize: 15; font.weight: Font.DemiBold }
    Label { visible: list.count > 0; anchors { right: parent.right; rightMargin: 144 } height: 28; text: "CPU"; font.pixelSize: 11; color: Theme.textDim }
    Label { visible: list.count > 0; anchors { right: parent.right; rightMargin: 74 } height: 28; text: "Memory"; font.pixelSize: 11; color: Theme.textDim }
    Label { visible: list.count === 0; y: 28; height: 28; text: "Measuring…"; color: Theme.textDim }
    ListView {
        id: list
        readonly property int most: Math.max(1, Math.min(12, Math.floor((box.height - y) / 32)))
        y: 28; width: parent.width; height: most * 32
        interactive: false
        activeFocusOnTab: true
        currentIndex: -1
        highlightMoveDuration: 0
        onActiveFocusChanged: if (activeFocus && currentIndex < 0) currentIndex = 0
        Keys.onDownPressed: incrementCurrentIndex()      // a list that does not scroll has no arrow keys of its own
        Keys.onUpPressed: decrementCurrentIndex()
        Keys.onReturnPressed: currentItem?.press()
        Keys.onEnterPressed: currentItem?.press()
        Keys.onDeletePressed: currentItem?.press()
        model: ScriptModel { values: Work.programs.slice(0, list.most); objectProp: "name" }
        delegate: ProgramRow {
            width: list.width
            current: list.activeFocus && ListView.isCurrentItem
            asking: box.asking === modelData.name
            onEnd: box.end(modelData)
        }
    }
}
