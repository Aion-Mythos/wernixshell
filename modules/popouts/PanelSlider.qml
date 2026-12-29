// A slider of the control panel: a bar with a slanted end, its icon at the left and the number at the right. Drag or click
// anywhere; a click on the icon is `iconClicked` when `iconButton` is on (it mutes). Tab focuses it, the arrows move it,
// Enter mutes. A volume past 100% fills it and shows its number.
import QtQuick
import qs.components
import qs.services

Item {
    id: slider
    property string icon
    property string text                     // what it sets, for a screen reader
    property bool iconButton: false
    property bool off: false                 // muted: the fill is grey
    property real value: 0                   // 0..1 of the bar
    readonly property real shown: Math.max(0, Math.min(1, value))
    readonly property color ink: off ? Theme.background : Theme.textOnAccent      // on the filled part
    signal moved(real v)
    signal iconClicked()
    implicitHeight: 36

    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: text
    Keys.onLeftPressed: moved(Math.max(0, value - 0.05))
    Keys.onRightPressed: moved(Math.max(value, Math.min(1, value + 0.05)))
    Keys.onReturnPressed: if (iconButton) iconClicked()

    Rectangle {
        anchors.fill: parent; clip: true; color: Theme.surfaceHigh
        // Starts outside the bar, so only its far end is slanted; when full, that end is outside too.
        Blade { visible: slider.shown > 0; x: -20; width: slider.width * slider.shown + 20 + (slider.shown > 0.995 ? 20 : 0); height: parent.height; color: slider.off ? Theme.textDim : Theme.accent }
    }
    Icon { x: 10; anchors.verticalCenter: parent.verticalCenter; text: slider.icon; size: 20; color: slider.shown * slider.width > 36 ? slider.ink : Theme.text }
    Label { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: Math.round(slider.value * 100); font.weight: Font.DemiBold
            color: slider.shown > 0.94 ? slider.ink : Theme.text }
    Rectangle { visible: slider.activeFocus; anchors { fill: parent; margins: -3 } color: "transparent"; border { width: 2; color: Theme.text } }
    MouseArea {
        property bool atIcon: false          // pressed on the icon and not dragged away yet
        property real start: 0
        anchors.fill: parent
        preventStealing: true                // the panel around it can scroll
        function update(x) { slider.moved(Math.max(0, Math.min(1, x / width))); }
        onPressed: e => { atIcon = slider.iconButton && e.x < 36; start = e.x; if (!atIcon) update(e.x); }
        onPositionChanged: e => { if (atIcon && Math.abs(e.x - start) > 8) atIcon = false; if (!atIcon) update(e.x); }
        onReleased: if (atIcon) slider.iconClicked()
    }
}
