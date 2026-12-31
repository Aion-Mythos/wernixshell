// The wallpaper switcher (Settings > Bar > Wallpaper switcher): click for the picker, scroll for the next or the one before, right
// click for a random one.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services
import "../../utils/Wallpapers.js" as Logic

BarButton {
    id: button
    visible: Settings.bar.wallpaper
    readonly property string screenName: QsWindow.window?.screen?.name ?? ""
    // The circle transition can grow from here (Wallpapers.origin).
    onScreenNameChanged: if (screenName !== "") Wallpapers.buttons[screenName] = button
    Component.onDestruction: if (Wallpapers.buttons[screenName] === button) delete Wallpapers.buttons[screenName]
    onClicked: Wallpapers.pickerOpen = !Wallpapers.pickerOpen
    Accessible.role: Accessible.Button
    Accessible.name: "Wallpaper"
    TapHandler { acceptedButtons: Qt.RightButton; onTapped: Wallpapers.random(button.screenName) }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property real left: 0                        // what a touchpad sent of the next notch
        onWheel: event => {
            const turned = Logic.turn(left, event.angleDelta.y);
            left = turned.left;
            if (turned.steps !== 0) Wallpapers.step(turned.steps, button.screenName);
        }
    }
    Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: "wallpaper"; color: Wallpapers.pickerOpen ? Theme.barMark : Theme.beginner ? Theme.barText : Theme.barDim
    }
}
