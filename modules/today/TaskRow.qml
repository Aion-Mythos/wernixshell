// One task in the list of the Today view, with a hexagon that fills when it is done: press it to tick it off, the cross
// removes it.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: row
    required property var modelData          // see services/Planner
    property bool current: false             // the keyboard is on it
    property int day                         // the day the list shows: its name is left out
    readonly property string when: Planner.when(modelData, day)
    function press() { if (!modelData.ahead) Planner.toggle(modelData); }
    readonly property color dim: current ? Theme.textOnAccent : Theme.textDim
    implicitHeight: Math.max(36, words.implicitHeight + 12)
    radius: Theme.radius(8)
    color: current ? Theme.accent : Qt.alpha(Theme.text, hover.hovered ? 0.08 : 0)
    HoverHandler { id: hover; cursorShape: row.modelData.ahead ? Qt.ArrowCursor : Qt.PointingHandCursor }
    TapHandler { onTapped: row.press() }

    // A later day of a repeating task cannot be ticked off yet.
    Icon { visible: row.modelData.ahead === true; x: 8; y: 9; height: 18; size: 18; color: row.dim; text: "schedule" }
    Hex { id: tick; visible: !row.modelData.ahead; x: 8; y: 9; size: 16; lineWidth: 2; line: row.current ? row.dim : Planner.late(row.modelData) ? Theme.error : row.dim
          fill: row.modelData.done ? line : "transparent"
          Icon { visible: row.modelData.done; anchors.centerIn: parent; text: "check"; size: 12; color: row.current ? Theme.accent : Theme.background } }
    Label {
        id: words
        anchors { left: tick.right; leftMargin: 12; right: due.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        text: row.modelData.text; textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; font.pixelSize: 15
        font.strikeout: row.modelData.done; color: row.current ? Theme.textOnAccent : row.modelData.done ? Theme.textDim : Theme.text
    }
    Label { id: due; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            opacity: cross.shown ? 0 : 1
            text: row.when; font.pixelSize: 12; color: !row.current && Planner.late(row.modelData) ? Theme.error : row.dim }
    Pill {
        id: cross
        readonly property bool shown: (hover.hovered || row.current) && !row.modelData.ahead
        visible: shown; flat: true; padding: 5
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        Icon { text: "close"; size: 16; color: row.dim }
        onClicked: Planner.remove(row.modelData)
    }
}
