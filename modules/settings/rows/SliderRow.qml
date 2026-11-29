// A tile with an icon, a title, a value read-out and a slider underneath. `warnAbove` shows the value in the error
// colour (for example volume above 100%).
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

ConnectedRect {
    id: row
    property string icon
    property string label
    property string valueLabel
    property real value: 0              // 0..1, or up to `to`
    property real to: 1
    property real warnAbove: Infinity
    signal moved(real value)
    signal committed()                  // the drag ended
    signal iconClicked()

    width: parent?.width ?? 400
    height: 84

    Icon {
        id: glyph
        x: 16; y: 16
        text: row.icon; size: 22; color: Theme.textDim
        MouseArea { anchors { fill: parent; margins: -6 } onClicked: row.iconClicked() }
    }
    Label { x: 50; y: 15; text: row.label; font.pixelSize: 14 }
    Label { anchors { right: parent.right; rightMargin: 16 } y: 15; text: row.valueLabel
            color: row.value > row.warnAbove ? Theme.error : Theme.textDim; font.pixelSize: 13 }
    Slider {
        x: 46; y: 44; width: parent.width - 62
        value: row.value / row.to
        onMoved: v => row.moved(v * row.to)
        onReleased: row.committed()
    }
}
