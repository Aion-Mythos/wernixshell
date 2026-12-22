// Bluetooth: power, scan for devices, pair / connect / disconnect / forget.
// shortcut: uses simple "just works" pairing; a device that asks for a PIN may fail to pair here.
import QtQuick
import Quickshell.Bluetooth
import Quickshell.Io
import qs.components
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Bluetooth"

    readonly property var adapter: Bluetooth.defaultAdapter
    // Connected first, then paired, then new ones. Nameless strangers are hidden (they're just noise).
    readonly property var devices: adapter ? adapter.devices.values.filter(d => d.name !== "" || d.paired).sort((a, b) =>
        (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name)) : []

    Component.onDestruction: if (adapter) adapter.discovering = false     // stop scanning when leaving the page
    Connections {                                                         // ...or closing Settings, which keeps the page loaded
        target: SettingsState
        function onOpenChanged() { if (!SettingsState.open && page.adapter) page.adapter.discovering = false; }
    }

    // BlueZ refuses to pair without an agent, and Quickshell has none, so bluetoothctl is it while this page is open.
    // It says yes only to pairing started here: nobody answers its prompt when a stranger asks.
    Process {
        running: SettingsState.open && (page.adapter?.enabled ?? false)
        command: ["bluetoothctl", "--agent", "NoInputNoOutput"]
        stdinEnabled: true                                                // it quits when its input closes
    }

    function glyph(icon) {
        return icon.includes("headphone") || icon.includes("headset") ? "headphones"
             : icon.includes("keyboard") ? "keyboard" : icon.includes("mouse") ? "mouse"
             : icon.includes("phone") ? "smartphone" : icon.includes("audio") ? "speaker" : "bluetooth";
    }

    StatusPage {
        visible: page.adapter === null
        icon: "bluetooth_disabled"; title: "No Bluetooth adapter"
        description: "Plug in or enable a Bluetooth adapter to pair devices."
    }
    StatusPage {
        visible: page.adapter !== null && !page.adapter.enabled
        icon: "bluetooth_disabled"; title: "Bluetooth is off"
        description: "Turn Bluetooth on to connect headphones, keyboards and more."
    }
    RowGroup {
        visible: page.adapter !== null
        ToggleRow {
            settingId: "bt.power"
            text: "Bluetooth"; subtext: ""
            checked: page.adapter?.enabled ?? false
            onToggled: v => { if (page.adapter) page.adapter.enabled = v; }
        }
        ToggleRow {
            settingId: "bt.scan"
            visible: page.adapter?.enabled ?? false
            text: "Scan for new devices"; subtext: "Set the device to pairing mode first."
            checked: page.adapter?.discovering ?? false
            onToggled: v => { if (page.adapter) page.adapter.discovering = v; }
        }
    }

    SectionHeader { visible: (page.adapter?.enabled ?? false) && page.devices.length > 0; text: "Devices" }
    StatusPage {
        visible: (page.adapter?.enabled ?? false) && page.devices.length === 0
        icon: "bluetooth"; title: "No devices yet"; description: "Turn on scanning, with the device in pairing mode, to find some."
    }
    RowGroup {
        visible: page.adapter?.enabled ?? false
        Repeater {
            model: page.adapter?.enabled ? page.devices : []
            ConnectedRect {
                id: row
                required property var modelData
                required property int index
                settingId: index === 0 ? "bt.devices" : ""
                width: parent.width; height: 60

                Row {
                    x: 16; height: parent.height; spacing: 14
                    Icon { text: page.glyph(row.modelData.icon); anchors.verticalCenter: parent.verticalCenter }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Label { text: row.modelData.name || row.modelData.address }
                        Label {
                            font.pixelSize: 12; color: Theme.textDim
                            text: (row.modelData.pairing ? "Pairing…" : row.modelData.connected ? "Connected" : row.modelData.paired ? "Paired" : "Not paired")
                                  + (row.modelData.batteryAvailable ? "  ·  " + Math.round(row.modelData.battery * 100) + "%" : "")
                        }
                    }
                }
                Row {
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    SettingsButton {
                        visible: row.modelData.connected
                        text: "Disconnect"
                        onClicked: row.modelData.disconnect()
                    }
                    SettingsButton {
                        visible: row.modelData.paired && !row.modelData.connected
                        text: "Forget"
                        onClicked: row.modelData.forget()
                    }
                    SettingsButton {
                        visible: !row.modelData.connected
                        text: row.modelData.paired ? "Connect" : "Pair"
                        onClicked: {
                            row.modelData.trusted = true;                 // lets it reconnect by itself later
                            if (row.modelData.paired) row.modelData.connect(); else row.modelData.pair();
                        }
                    }
                }
            }
        }
    }
}
