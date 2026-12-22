// Quick settings: the switches you reach for most, and the Settings button.
import QtQuick
import Quickshell.Bluetooth
import Quickshell.Networking
import qs.components
import qs.services

Column {
    id: col
    spacing: 12
    width: 340
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property string connectedName: wifi?.networks.values.find(n => n.connected)?.name ?? ""

    Grid {
        columns: 2; spacing: 8; width: parent.width
        readonly property real cellW: (width - spacing) / 2
        QuickToggle { width: parent.cellW; icon: Networking.wifiEnabled ? "wifi" : "wifi_off"; text: Networking.wifiEnabled ? (col.connectedName !== "" ? col.connectedName : "Wi-Fi") : "Wi-Fi off"; active: Networking.wifiEnabled
                      onClicked: Networking.wifiEnabled = !Networking.wifiEnabled }
        QuickToggle { width: parent.cellW; icon: col.adapter?.enabled ? "bluetooth" : "bluetooth_disabled"; text: "Bluetooth"; active: col.adapter?.enabled ?? false
                      visible: col.adapter !== null; onClicked: col.adapter.enabled = !col.adapter.enabled }
        QuickToggle { width: parent.cellW; icon: Notifs.dnd ? "notifications_off" : "notifications"; text: "Do not disturb"; active: Notifs.dnd
                      onClicked: Notifs.dnd = !Notifs.dnd }
        QuickToggle { width: parent.cellW; icon: "coffee"; text: "Keep awake"; active: KeepAwake.on; onClicked: KeepAwake.toggle() }
        QuickToggle { width: parent.cellW; icon: "laptop_chromebook"; text: "Lid awake"; active: LidAwake.on; onClicked: LidAwake.toggle() }
        QuickToggle { width: parent.cellW; icon: "sports_esports"; text: "Game mode"; active: GameMode.on; onClicked: GameMode.toggle() }
    }
    Row {
        width: parent.width; spacing: 8
        Rectangle {     // the Settings button, as a pill
            width: parent.width - 8 - 42; height: 42; radius: 21
            color: Theme.accent
            Row { anchors.centerIn: parent; spacing: 8
                  Icon { anchors.verticalCenter: parent.verticalCenter; text: "settings"; size: 20; color: Theme.textOnAccent }
                  Label { anchors.verticalCenter: parent.verticalCenter; text: "Settings"; color: Theme.textOnAccent; font.pixelSize: 14 } }
            Rectangle { anchors.fill: parent; radius: parent.radius; color: Qt.alpha(Theme.textOnAccent, hover.hovered ? 0.1 : 0) }
            HoverHandler { id: hover }
            TapHandler { onTapped: { SettingsState.open = true; PopoutState.close(); } }
        }
        Rectangle {     // the session (power) menu
            width: 42; height: 42; radius: 21
            color: Theme.surfaceHigh
            Icon { anchors.centerIn: parent; text: "power_settings_new"; size: 22 }
            Rectangle { anchors.fill: parent; radius: parent.radius; color: Qt.alpha(Theme.text, powerHover.hovered ? 0.1 : 0) }
            HoverHandler { id: powerHover }
            TapHandler { onTapped: { PopoutState.close(); SessionState.open = true; } }
        }
    }
}
