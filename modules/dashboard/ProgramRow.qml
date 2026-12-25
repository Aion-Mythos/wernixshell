// One busy program: its name, its share of the processor, its memory, and End when it is yours to close.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: row
    required property var modelData          // see programs() in utils/Work.js
    property bool current: false             // the keyboard is on it
    property bool asking: false
    signal end()
    function press() { if (modelData.pids.length > 0) end(); }
    readonly property color ink: current ? Theme.textOnAccent : Theme.text
    height: 32
    radius: Theme.radius(8)
    color: current ? Theme.accent : hover.hovered ? Theme.surface : "transparent"
    HoverHandler { id: hover }
    Label { x: row.current ? 8 : 0; width: parent.width - 196 - x; height: parent.height; elide: Text.ElideRight; text: row.modelData.name; textFormat: Text.PlainText; color: row.ink }
    Label { anchors { right: parent.right; rightMargin: 144 } height: parent.height; text: Math.round(row.modelData.cpu * 100) + "%"; color: row.ink; font.weight: Font.DemiBold }
    Label { anchors { right: parent.right; rightMargin: 74 } height: parent.height; text: (row.modelData.memory * SystemStats.memoryTotalGb).toFixed(1) + " GB"; color: row.ink }
    Pill {
        visible: row.modelData.pids.length > 0
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        width: 58; implicitHeight: 24; padding: 4
        color: row.asking ? Theme.error : row.current ? Qt.alpha(row.ink, 0.16) : Theme.surfaceHigh
        Label { text: row.asking ? "Sure?" : "End"; color: row.asking ? Theme.background : row.ink }
        onClicked: row.press()
    }
}
