// Wizard step 6: done, with one optional extra.
import QtQuick
import qs.components
import qs.config
import qs.services

Item {
    Column {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(parent.width, 480)
        spacing: 18
        Item {
            width: 62; height: 72
            Hex { size: 72; fill: Theme.accent }
            Icon { anchors.centerIn: parent; text: "check"; size: 36; color: Theme.textOnAccent }
        }
        Label { text: "You are set"; font.family: Theme.fontTitle; font.pixelSize: 44 }
        Label { width: parent.width; wrapMode: Text.WordWrap
                text: "Find everything else in Settings. You can see this tour again from Settings > About."; color: Theme.textDim; font.pixelSize: 15 }
        Rectangle {
            width: parent.width; height: 52; color: Theme.surfaceHigh
            Label { anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter } text: "Turn on the lock screen (experimental)"; font.pixelSize: 13 }
            Toggle { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                     checked: Settings.lock.enabled; onToggled: v => Settings.set("lock", "enabled", v) }
        }
    }
}
