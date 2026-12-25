// The small Bluetooth menu in the control panel: the paired devices, a switch that looks for new ones, and a way to all
// Bluetooth settings. It stops looking when it closes.
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import qs.components
import qs.services
import "../../utils/Devices.js" as Devices

CutShape {
    id: menu
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property bool finding: adapter?.discovering ?? false
    // New devices only while you look for them.
    readonly property var devices: on ? Devices.sortDevices(adapter.devices.values).filter(d => d.paired || finding || d.pairing) : []
    function find(yes) { if (adapter) adapter.discovering = yes; }
    Component.onDestruction: if (finding) find(false)

    // BlueZ refuses to pair without an agent, see modules/settings/pages/Bluetooth.qml.
    Process {
        running: menu.on
        command: ["bluetoothctl", "--agent", "NoInputNoOutput"]
        stdinEnabled: true                   // it quits when its input closes
    }

    implicitHeight: list.height + 16
    fill: Theme.surface; bottomRight: 20

    Column {
        id: list
        y: 8; x: 8; width: parent.width - 16
        Label { visible: menu.devices.length === 0; x: 12; width: parent.width - 24; height: 40; color: Theme.textDim; elide: Text.ElideRight
                text: !menu.on ? "Bluetooth is off" : menu.finding ? "Looking. Set the device to pairing mode." : "No paired devices" }
        ListView {
            id: view
            visible: count > 0
            width: parent.width; height: Math.min(contentHeight, 240)      // six rows
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: menu.devices; objectProp: "address" }
            delegate: PopoutRow {
                required property var modelData
                required property int index
                readonly property string charge: modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : ""
                readonly property bool busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting
                width: view.width
                icon: Devices.deviceIcon(modelData.icon); text: modelData.name || modelData.address
                checked: modelData.connected
                note: modelData.pairing ? "Pairing…" : busy ? "Connecting…" : modelData.connected ? charge || "Connected" : modelData.paired ? charge : "New"
                action: busy ? "" : modelData.connected ? "Disconnect" : modelData.paired ? "Connect" : "Pair"
                onActiveFocusChanged: if (activeFocus) view.positionViewAtIndex(index, ListView.Contain)
                onClicked: {
                    if (busy) return;
                    if (modelData.connected) { modelData.disconnect(); return; }
                    modelData.trusted = true;                 // lets it reconnect by itself later
                    if (modelData.paired) modelData.connect(); else modelData.pair();
                }
            }
        }
        PopoutRow {
            visible: menu.on
            text: "Find new devices"
            onClicked: menu.find(!menu.finding)
            Toggle { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } checked: menu.finding; onToggled: v => menu.find(v) }
        }
        PopoutRow { icon: "settings"; text: "All Bluetooth settings"; onClicked: PopoutState.openSettings("Bluetooth") }
    }
}
