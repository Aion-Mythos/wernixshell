// The notifications that just came: they slide out of the rail in the bottom corner, beside the panel button, on the focused
// monitor only. The newest is at the bottom. It shows the newest three; the others wait for a free place, and a line above
// says how many there are.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.services

Variants {
    model: Quickshell.screens
    PanelWindow {
        id: win
        required property var modelData
        readonly property bool right: Theme.beginner || Theme.barPosition === "right"      // beside the clock
        readonly property var shown: Notifs.shownPopups
        readonly property int waiting: Notifs.popups.length - shown.length
        screen: modelData
        property var cards: []                    // what is drawn: the shown ones and those still sliding back into the rail
        onShownChanged: cards = [...shown, ...cards.filter(c => !shown.some(r => r.id === c.id))].sort((a, b) => b.id - a.id)
        visible: cards.length > 0 && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
        anchors { bottom: true; left: !right; right: right }
        margins { bottom: Theme.barBottom + 24; left: Theme.barLeft; right: Theme.barRight }
        implicitWidth: 420
        implicitHeight: Math.max(1, stack.implicitHeight)
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "wernixshell-popouts"
        WlrLayershell.keyboardFocus: Notifs.replyCard?.popup ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        function drop(id) { if (!shown.some(r => r.id === id)) cards = cards.filter(c => c.id !== id); }
        Column {
            id: stack
            width: parent.width
            spacing: 8
            CutShape {
                visible: win.waiting > 0
                width: parent.width; height: 48; fill: Theme.panel
                topRight: win.right ? 0 : 16; topLeft: win.right ? 16 : 0
                Label { x: 20; anchors.verticalCenter: parent.verticalCenter; text: win.waiting + " more waiting"; color: Theme.textDim }
                Row {
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    TextButton { quiet: true; text: "Hide all"; onClicked: Notifs.popups = [] }
                    TextButton { quiet: true; text: "Show all"; onClicked: Notifs.panelOpen = true }
                }
            }
            Repeater {
                // ScriptModel keeps existing cards (and their timers) when the list changes; a bare array would rebuild them all.
                model: ScriptModel { values: [...win.cards].reverse(); objectProp: "id" }
                NotifCard {
                    id: card
                    required property var modelData
                    property real out: 0                  // 0: still in the rail, 1: all the way out
                    property bool ready: false
                    readonly property bool wanted: ready && win.shown.some(r => r.id === modelData.id)
                    Component.onCompleted: ready = true
                    onWantedChanged: out = wanted ? 1 : 0
                    onOutChanged: if (out === 0 && ready && !wanted) Qt.callLater(win.drop, modelData.id)
                    enabled: wanted
                    Behavior on out { NumberAnimation { duration: Theme.dur(300); easing.type: Theme.ease } }
                    transform: Translate { x: (win.right ? 1 : -1) * card.width * (1 - card.out) }
                    rec: modelData; popup: true; mirrored: win.right; width: stack.width
                }
            }
        }
    }
}
