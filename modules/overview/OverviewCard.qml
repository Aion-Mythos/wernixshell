// One workspace in the overview: a cut block with its number in big letters and under it a small copy of its screen with
// its windows. The one you are on is a solid accent block. Click it to go there; a window dragged over it lights it up.
import QtQuick
import Quickshell
import qs.components
import qs.services

Item {
    id: card
    required property var workspace              // { id, name, special }, see utils/Overview.js
    required property var windows                // [{ key, toplevel, place }]
    property bool current: false                 // the one you are on
    property bool selected: false                // the one the keyboard is on
    property bool live: false
    property real screenWidth: width
    property real screenHeight: height
    signal chosen()
    signal windowChosen(var toplevel)
    signal windowClosed(var toplevel)
    signal windowFloatToggled(var toplevel)
    signal windowMoved(var toplevel, var workspace)
    property int dragged: 0                      // windows being dragged from here: they go over the other cards
    z: dragged > 0 ? 1 : 0

    readonly property string title: workspace.special ? workspace.name.slice("special:".length) : workspace.name
    readonly property color ink: current ? Theme.textOnAccent : Theme.text
    readonly property bool lit: selected || drop.containsDrag

    CutShape {
        anchors.fill: parent
        topRight: 36; bottomLeft: 14                    // no more than twice the inset, or the cut eats the screen
        fill: card.current ? Theme.accent : hover.hovered || card.lit ? Theme.surfaceTop : Theme.surfaceHigh
        line: card.lit ? (card.current ? Theme.text : Theme.accent) : "transparent"
        lineWidth: 4
    }
    HoverHandler { id: hover }
    TapHandler { onTapped: card.chosen() }
    DropArea {
        id: drop
        readonly property var workspace: card.workspace
        anchors.fill: parent
    }
    Label {
        x: 16; width: parent.width - 60; height: parent.height - card.screenHeight - 8
        text: card.title; elide: Text.ElideRight
        font.weight: Font.DemiBold; font.pixelSize: card.title.length > 2 ? 22 : 44
        color: card.ink
    }
    Item {
        x: 8; y: parent.height - card.screenHeight - 8
        width: card.screenWidth; height: card.screenHeight
        Rectangle { anchors.fill: parent; color: Theme.background }
        Label { visible: card.windows.length === 0; anchors.centerIn: parent; text: "Empty"; color: Theme.textDim }

        Repeater {
            model: ScriptModel { values: card.windows; objectProp: "key" }
            OverviewWindow {
                id: win
                live: card.live
                onDraggingChanged: card.dragged += dragging ? 1 : -1
                z: dragging ? 1 : 0
                onChosen: card.windowChosen(toplevel)
                onCloseAsked: card.windowClosed(toplevel)
                onFloatToggled: card.windowFloatToggled(toplevel)
                onMovedTo: workspace => card.windowMoved(toplevel, workspace)
            }
        }
    }
}
