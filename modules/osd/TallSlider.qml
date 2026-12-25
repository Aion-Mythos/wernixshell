// A tall slider: one solid block that fills from the bottom, with its icon at the foot. Drag or click anywhere, or scroll;
// a click on the icon is `iconClicked`. Above `limit` the fill is red, for a volume past 100%.
import QtQuick
import qs.components
import qs.services

Item {
    id: slider
    property string icon
    property string text                     // what it sets, for a screen reader
    property bool off: false                 // muted: the fill is grey
    property bool iconButton: false
    property real value: 0                   // 0..1 of the block
    property real limit: 1                   // where the red part starts
    readonly property real shown: Math.max(0, Math.min(1, value))
    signal moved(real v)
    signal iconClicked()
    implicitWidth: 44; implicitHeight: 170
    Accessible.role: Accessible.Slider
    Accessible.name: text

    // The same block three times, each cut off where the next one starts: empty, filled, and past the limit.
    Repeater {
        model: [{ from: () => 0, to: () => 1, fill: () => Theme.surfaceHigh, ink: () => Theme.text },
                { from: () => 0, to: () => Math.min(slider.shown, slider.limit), fill: () => slider.off ? Theme.textDim : Theme.accent, ink: () => slider.off ? Theme.background : Theme.textOnAccent },
                { from: () => slider.limit, to: () => slider.shown, fill: () => Theme.error, ink: () => Theme.c("onError") }]
        Item {
            id: layer
            required property var modelData
            width: slider.width
            height: Math.max(0, modelData.to() - modelData.from()) * slider.height
            y: slider.height * (1 - modelData.from()) - height
            clip: true
            Item {
                y: -layer.y; width: slider.width; height: slider.height
                CutShape { anchors.fill: parent; fill: layer.modelData.fill(); topLeft: 12; bottomRight: 12 }
                Icon { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 12 } text: slider.icon; size: 22; color: layer.modelData.ink() }
            }
        }
    }
    MouseArea {
        property bool atIcon: false          // pressed on the icon and not dragged away yet
        property real start: 0
        anchors.fill: parent
        function update(y) { slider.moved(Math.max(0, Math.min(1, 1 - y / height))); }
        onPressed: e => { atIcon = slider.iconButton && e.y > height - 44; start = e.y; if (!atIcon) update(e.y); }
        onPositionChanged: e => { if (atIcon && Math.abs(e.y - start) > 8) atIcon = false; if (!atIcon) update(e.y); }
        onReleased: if (atIcon) slider.iconClicked()
        onWheel: e => slider.moved(Math.max(0, Math.min(1, slider.value + e.angleDelta.y / 120 * 0.05)))
    }
}
