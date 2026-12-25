// One look of the dashboard's time to choose from: the real thing (modules/dashboard/BigTime.qml), small. The chosen one has an
// accent outline and name.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.modules.dashboard
import qs.services

Item {
    id: card
    required property string look
    required property string name
    readonly property bool on: Settings.dashboard.look === look
    function pick() { Settings.set("dashboard", "look", look); }
    activeFocusOnTab: true
    Keys.onReturnPressed: pick()
    Keys.onSpacePressed: pick()
    Accessible.role: Accessible.RadioButton
    Accessible.name: name
    Accessible.checked: on
    Accessible.onPressAction: pick()
    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle {
        anchors { fill: parent; bottomMargin: 28 }
        color: over.hovered || card.activeFocus ? Theme.surfaceHigh : Theme.surface; clip: true
        Item {
            enabled: false
            width: 1000; height: width * parent.height / parent.width
            scale: parent.width / width; transformOrigin: Item.TopLeft
            BigTime { x: 72; y: (parent.height - implicitHeight) / 2; look: card.look; date: clock.date; room: Qt.size(860, 1000) }
        }
        CutCorners { size: 20 }
    }
    CutShape { anchors { fill: parent; bottomMargin: 28 } fill: "transparent"; line: card.on ? Theme.accent : "transparent"; lineWidth: 3; topRight: 20; bottomLeft: 20 }
    Label { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } height: 20; text: card.name; color: card.on ? Theme.accent : Theme.textDim }
    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: card.pick() }
}
