// The small Wi-Fi menu in the control panel: the networks in reach, and a way to all network settings. It looks for networks
// only while it exists.
import QtQuick
import Quickshell
import Quickshell.Networking
import qs.components
import qs.services
import "../../utils/Devices.js" as Devices

CutShape {
    id: menu
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property bool on: wifi !== null && Networking.wifiEnabled
    readonly property var networks: on ? Devices.sortNetworks(wifi.networks.values) : []
    property string asking: ""               // the network whose password field is open
    // A Binding also works when the adapter appears later, and puts the old value back when the menu closes.
    Binding { target: menu.wifi; property: "scannerEnabled"; value: true; when: menu.on }

    implicitHeight: list.height + 16
    fill: Theme.surface; bottomRight: 20

    Column {
        id: list
        y: 8; x: 8; width: parent.width - 16
        Label { visible: menu.networks.length === 0; x: 12; width: parent.width - 24; height: 40; color: Theme.textDim; elide: Text.ElideRight
                text: menu.wifi === null ? "No Wi-Fi adapter" : !Networking.wifiHardwareEnabled ? "Turned off by a hardware switch" : !menu.on ? "Wi-Fi is off" : "Looking for networks…" }
        ListView {
            id: view
            visible: count > 0
            width: parent.width; height: Math.min(contentHeight, 240)      // six rows
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // ScriptModel keeps the rows when the signal changes the order; a bare array would lose a half-typed password.
            model: ScriptModel { values: menu.networks; objectProp: "name" }
            delegate: WifiRow {
                required property int index
                width: view.width
                asking: menu.asking === network.name
                onAsk: open => menu.asking = open ? network.name : ""
                onReached: view.positionViewAtIndex(index, ListView.Contain)
            }
        }
        PopoutRow { icon: "settings"; text: "All network settings"; onClicked: PopoutState.openSettings("Network") }
    }
}
