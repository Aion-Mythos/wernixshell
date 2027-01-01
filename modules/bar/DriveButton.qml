// USB drives and memory cards: in the bar only while one is plugged in. Click to open or eject it. When one is plugged in
// its popout shows by itself for a moment, unless you do not want to be disturbed.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.services

BarButton {
    id: button
    visible: Drives.list.length > 0
    onClicked: PopoutState.toggle("drives", button)
    Icon { anchors.verticalCenter: parent.verticalCenter; text: "usb"; color: PopoutState.current === "drives" ? Theme.barMark : Theme.barDim }
    Connections { target: Drives; function onArrived() { placed.restart(); } }
    Timer {      // the bar needs a moment to give the button its place
        id: placed
        interval: 200
        onTriggered: if (button.QsWindow.window?.screen?.name === Hyprland.focusedMonitor?.name && !Notifs.dnd && !GameMode.on && !Notifs.panelOpen && !Notifs.drawerOpen && PopoutState.current === "") PopoutState.peek("drives", button)
    }
}
