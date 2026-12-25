// Shows that the screen is being recorded: a red dot and how long it has been running (only the dot in a vertical bar).
// Click to stop. It is in the bar only while a recording runs.
import QtQuick
import qs.components
import qs.services

BarButton {
    visible: Capture.recording
    onClicked: Capture.stop()
    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.barVertical ? 18 : 10; height: 18                  // in a vertical bar as wide as the other icons
        Rectangle { anchors.centerIn: parent; width: 10; height: 10; radius: 5; color: Theme.barError }
    }
    Label { visible: !Theme.barVertical; anchors.verticalCenter: parent.verticalCenter; text: Capture.time; font.pixelSize: 12 }
}
