// A slider that is one solid block: the filled part is the value, the icon and the percentage stand inside it and change
// colour where the fill passes under them. Drag or click anywhere; a click on the icon is `iconClicked` when `iconButton` is
// on (it mutes). Above `limit` the fill is red, for a volume past 100%. Tab focuses it, the arrows move it, Enter mutes.
import QtQuick
import qs.components
import qs.services

Item {
    id: slider
    property string icon
    property string text                     // what it sets, for a screen reader
    property bool iconButton: false
    property bool off: false                 // muted: the fill is grey
    property real value: 0                   // 0..1 of the block
    property real limit: 1                   // where the red part starts
    property int percent: Math.round(value * 100)
    property int numberSize: 22
    property int iconSize: 24
    property int inset: 16                   // before the icon
    property color back: Theme.surfaceHigh
    property real topLeft: 0
    property real topRight: 0
    property real bottomRight: height * 0.3
    property real bottomLeft: 0
    readonly property real shown: Math.max(0, Math.min(1, value))
    signal moved(real v)
    signal iconClicked()
    implicitHeight: 52

    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: text
    Keys.onLeftPressed: moved(Math.max(0, value - 0.05))
    Keys.onRightPressed: moved(Math.max(value, Math.min(1, value + 0.05)))
    Keys.onReturnPressed: if (iconButton) iconClicked()

    // The same block three times, each cut off where the next one starts: empty, filled, and past the limit.
    Repeater {
        model: [{ from: () => 0, to: () => 1, fill: () => slider.back, ink: () => slider.off ? Theme.textDim : Theme.text },
                { from: () => 0, to: () => Math.min(slider.shown, slider.limit), fill: () => slider.off ? Theme.textDim : Theme.accent, ink: () => slider.off ? Theme.background : Theme.textOnAccent },
                { from: () => slider.limit, to: () => slider.shown, fill: () => Theme.error, ink: () => Theme.c("onError") }]
        Item {
            id: layer
            required property var modelData
            readonly property color ink: modelData.ink()
            x: modelData.from() * slider.width
            width: Math.max(0, modelData.to() * slider.width - x); height: slider.height
            clip: true
            Item {
                x: -layer.x; width: slider.width; height: slider.height
                CutShape { anchors.fill: parent; fill: layer.modelData.fill()
                           topLeft: slider.topLeft; topRight: slider.topRight; bottomRight: slider.bottomRight; bottomLeft: slider.bottomLeft }
                Icon { id: glyph; x: slider.inset; anchors.verticalCenter: parent.verticalCenter; text: slider.icon; size: slider.iconSize; color: layer.ink }
                Label { anchors { left: glyph.right; leftMargin: slider.inset * 0.75; verticalCenter: parent.verticalCenter }
                        text: slider.percent + "%"; font.family: Theme.fontTitle; font.pixelSize: slider.numberSize; color: layer.ink }
            }
        }
    }
    CutShape {
        visible: slider.activeFocus
        anchors { fill: parent; margins: -4 }
        fill: "transparent"; line: Theme.text; lineWidth: 2
        topLeft: slider.topLeft; topRight: slider.topRight; bottomRight: slider.bottomRight; bottomLeft: slider.bottomLeft
    }
    MouseArea {
        id: mouse
        property bool atIcon: false          // pressed on the icon and not dragged away yet
        anchors.fill: parent
        preventStealing: true                // the panel around it can scroll
        function update(x) { slider.moved(Math.max(0, Math.min(1, x / width))); }
        onPressed: e => { atIcon = slider.iconButton && e.x < slider.inset * 1.5 + slider.iconSize; start = e.x; if (!atIcon) update(e.x); }
        property real start: 0
        onPositionChanged: e => { if (atIcon && Math.abs(e.x - start) > 8) atIcon = false; if (!atIcon) update(e.x); }
        onReleased: if (atIcon) slider.iconClicked()
    }
}
