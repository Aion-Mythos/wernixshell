// Bluetooth: power, scan for devices, pair / connect / disconnect / forget.
// shortcut: uses simple "just works" pairing; a device that asks for a PIN may fail to pair here.
import QtQuick
import Quickshell.Bluetooth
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

    function glyph(icon) {
        return icon.includes("headphone") || icon.includes("headset") ? "headphones"
             : icon.includes("keyboard") ? "keyboard" : icon.includes("mouse") ? "mouse"
             : icon.includes("phone") ? "smartphone" : icon.includes("audio") ? "speaker" : "bluetooth";
    }

    RowGroup {
        ToggleRow {
            settingId: "bt.power"
            text: "Bluetooth"; subtext: page.adapter ? "Turn the adapter on or off." : "No Bluetooth adapter found."
            checked: page.adapter?.enabled ?? false
            onToggled: v => { if (page.adapter) page.adapter.enabled = v; }
        }
        ToggleRow {
            settingId: "bt.scan"
            visible: page.adapter?.enabled ?? false
            text: "Scan for new devices"; subtext: "Put your device in pairing mode, then scan."
            checked: page.adapter?.discovering ?? false
            onToggled: v => { if (page.adapter) page.adapter.discovering = v; }
        }
    }

    SectionHeader { visible: page.adapter?.enabled ?? false; text: page.devices.length ? "Devices" : "No devices yet. Turn on scanning to find some." }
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
                color: modelData.connected ? Theme.secondaryContainer : Theme.surface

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
                    Pill {
                        visible: row.modelData.connected
                        implicitHeight: 34
                        Label { text: "Disconnect" }
                        onClicked: row.modelData.disconnect()
                    }
                    Pill {
                        visible: row.modelData.paired && !row.modelData.connected
                        implicitHeight: 34
                        Label { text: "Forget" }
                        onClicked: row.modelData.forget()
                    }
                    Pill {
                        visible: !row.modelData.connected
                        implicitHeight: 34
                        color: Theme.accent
                        Label { text: row.modelData.paired ? "Connect" : "Pair"; color: Theme.onAccent }
                        onClicked: row.modelData.paired ? row.modelData.connect() : row.modelData.pair()
                    }
                }
            }
        }
    }
}
