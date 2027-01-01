// The taskbar: Start, Search and the apps in the middle (or at the left); tray, wallpaper switcher, network and volume,
// battery and the clock at the right. It is laid out 48 px high and scaled to the chosen size, like the bar.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config
import qs.modules.bar
import qs.modules.beginner
import qs.services

PanelWindow {
    id: bar
    anchors { bottom: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    WlrLayershell.namespace: "wernixshell-bar"
    color: "transparent"

    Component {
        id: content
        Item {
            Item {
                id: area
                readonly property real unit: Theme.barHeight / 48
                width: parent.width / unit; height: 48
                scale: unit
                transformOrigin: Item.TopLeft

                Rectangle { anchors.fill: parent; color: Theme.panel }
                Rectangle { width: parent.width; height: 1; color: Theme.edge }

                Row {
                    id: end
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 8
                    RecordButton { anchors.verticalCenter: parent.verticalCenter }      // shown while recording
                    Tray { anchors.verticalCenter: parent.verticalCenter }
                    DriveButton { anchors.verticalCenter: parent.verticalCenter }       // shown while a USB drive is in
                    PhoneButton { anchors.verticalCenter: parent.verticalCenter }       // shown while your phone is in reach
                    WallpaperButton { anchors.verticalCenter: parent.verticalCenter }
                    VpnButton { anchors.verticalCenter: parent.verticalCenter }         // shown while a VPN is on
                    StatusButton { anchors.verticalCenter: parent.verticalCenter }
                    BatteryIndicator { anchors.verticalCenter: parent.verticalCenter }
                    Row {                                       // unread notifications, or Do Not Disturb
                        anchors.verticalCenter: parent.verticalCenter
                        visible: Unread.count > 0 || Notifs.dnd
                        spacing: 2
                        Icon { anchors.verticalCenter: parent.verticalCenter; size: 18
                               text: Notifs.dnd ? "notifications_off" : "notifications"; color: Notifs.dnd ? Theme.textDim : Theme.text }
                        Label { anchors.verticalCenter: parent.verticalCenter; visible: Unread.count > 0; text: Unread.count
                                font.weight: Font.DemiBold; color: Notifs.dnd ? Theme.textDim : Theme.text }
                        TapHandler { onTapped: BeginnerState.notificationsOpen = !BeginnerState.notificationsOpen }
                    }
                    Clock { anchors.verticalCenter: parent.verticalCenter; action: () => BeginnerState.notificationsOpen = !BeginnerState.notificationsOpen }
                }

                Row {
                    id: main
                    // Centred on the screen while that keeps clear of the right side, else pushed left of it.
                    x: Settings.beginner.centred ? Math.max(8, Math.min((area.width - width) / 2, end.x - width - 16)) : 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    TaskButton { name: "Start"; active: LauncherState.open; onClicked: LauncherState.toggle()
                                 WernixMark { anchors.centerIn: parent; size: 26 } }
                    TaskButton { name: "Search"; active: QuickState.open; onClicked: QuickState.toggle()
                                 Icon { anchors.centerIn: parent; text: "search"; size: 22; color: Theme.text } }
                    TaskbarApps { room: end.x - 2 * 44 - 40 }
                }
            }
        }
    }
    // Shapes made before the window is on the screen are sometimes never painted, so the content waits for it.
    Loader { anchors.fill: parent; active: bar.backingWindowVisible; sourceComponent: content }
}
