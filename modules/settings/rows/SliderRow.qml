// A row with a title, a value read-out on the right and a slider underneath. `warnAbove` shows the value in the error
// colour (for example volume above 100%). With `iconButton: true` a mute-style button with `icon` sits before the title.
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

ConnectedRect {
    id: row
    property string icon
    property bool iconButton: false
    property string label
    property string valueLabel
    property real value: 0              // 0..1, or up to `to`
    property real to: 1
    property real warnAbove: Infinity
    signal moved(real value)
    signal committed()                  // the drag ended
    signal iconClicked()

    width: parent?.width ?? 400
    height: 78

    Item {
        id: head
        x: 16; y: 12; width: parent.width - 32; height: 24
        Item {      // the optional mute button
            id: mute
            visible: row.iconButton
            width: visible ? 28 : 0; height: 24
            Icon { anchors.centerIn: parent; text: row.icon; size: 20; color: muteHover.hovered ? Theme.text : Theme.textDim }
            HoverHandler { id: muteHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: row.iconClicked() }
        }
        Label { id: title; x: mute.width; anchors.verticalCenter: parent.verticalCenter; text: row.label; font.pixelSize: 14
                width: Math.min(implicitWidth, parent.width - x - 120) ; elide: Text.ElideRight }
        ResetButton { visible: row.canReset; x: title.x + title.width + 6; anchors.verticalCenter: parent.verticalCenter; onReset: row.resetSetting() }
        Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: row.valueLabel
                color: row.value > row.warnAbove ? Theme.error : Theme.textDim; font.pixelSize: 13; font.family: Theme.fontMono }
    }
    SettingsSlider {
        x: 12; y: 40; width: parent.width - 24
        value: row.value / row.to
        onMoved: v => row.moved(v * row.to)
        onReleased: row.committed()
    }
}
