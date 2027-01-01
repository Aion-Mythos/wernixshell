// Your phone: a small mark in the bar and on the taskbar, only while a paired one is in reach. Click for its battery and
// what you can do with it.
import QtQuick
import qs.components
import qs.config
import qs.services

BarButton {
    id: button
    visible: Settings.phone.mark && Phone.inReach
    onClicked: PopoutState.toggle("phone", button)
    Accessible.role: Accessible.Button
    Accessible.name: "Phone"
    Accessible.onPressAction: clicked()
    Icon { anchors.verticalCenter: parent.verticalCenter; text: "smartphone"; color: PopoutState.current === "phone" ? Theme.barMark : Theme.barDim }
}
