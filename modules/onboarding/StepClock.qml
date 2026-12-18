// Wizard step 4: pick a clock style. It is used on the lock screen and, if you switch it on, on the desktop.
import QtQuick
import qs.components
import qs.config
import qs.modules.lock
import qs.services
import "../../utils/LockStyles.js" as LockStyles

Item {
    id: step
    Flickable {
        anchors { fill: parent; bottomMargin: 56 }
        contentHeight: grid.height + 8
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Flow {
            id: grid
            width: parent.width; spacing: 12
            Repeater {
                model: LockStyles.CLOCK_STYLES
                Choice {
                    id: tile
                    required property var modelData
                    width: (grid.width - 24) / 3; height: 120
                    selected: Settings.lock.clockStyle === modelData.value
                    onClicked: Settings.setMany("lock", { clockStyle: modelData.value, preset: "" })
                    Item { id: stage; x: 0; y: 0; width: parent.width; height: 96; clip: true
                           LockClock { id: sample; style: tile.modelData.value; showDate: false; anchors.centerIn: parent
                                       scale: Math.min(0.2 * 1, 84 / Math.max(1, implicitHeight), (tile.width - 20) / Math.max(1, implicitWidth)); transformOrigin: Item.Center } }
                    Label { x: 12; y: 98; width: parent.width - 24; elide: Text.ElideRight; text: tile.modelData.label; font.pixelSize: 12; color: Theme.textDim }
                }
            }
        }
    }
    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 46; radius: Theme.radius(14); color: Theme.surfaceHigh
        Label { anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter } text: "Also show this clock on the desktop"; font.pixelSize: 14 }
        Toggle { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                 checked: Settings.desktop.clock && Settings.desktop.clockStyle === Settings.lock.clockStyle
                 onToggled: v => Settings.setMany("desktop", v ? { clock: true, clockStyle: Settings.lock.clockStyle } : { clock: false }) }
    }
}
