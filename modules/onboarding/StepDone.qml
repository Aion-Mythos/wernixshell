// Wizard step 6: done, with two optional extras.
import QtQuick
import qs.components
import qs.config
import qs.services

Item {
    Column {
        anchors.centerIn: parent
        spacing: 18
        Icon { anchors.horizontalCenter: parent.horizontalCenter; text: "check_circle"; size: 64; color: Theme.accent }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: "You are set"; font.pixelSize: 30; font.weight: Font.DemiBold }
        Label { anchors.horizontalCenter: parent.horizontalCenter; width: 440; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                text: "Find everything else in Settings. You can see this tour again from Settings > About."; color: Theme.textDim; font.pixelSize: 15 }
        Rectangle {
            width: 440; height: 52; radius: Theme.radius(14); color: Theme.surfaceHigh
            Label { anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter } text: "Turn on the lock screen (experimental)"; font.pixelSize: 14 }
            Toggle { anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                     checked: Settings.lock.enabled; onToggled: v => Settings.set("lock", "enabled", v) }
        }
    }
}
