// Wi-Fi: on/off, nearby networks, connect (with a password for new secured ones), disconnect, forget.
// Uses Quickshell's built-in NetworkManager support, so the password goes straight to NetworkManager
// and never appears on a command line.
import QtQuick
import Quickshell
import Quickshell.Networking
import qs.components
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Network"

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    // Connected first, then strongest signal first.
    readonly property var networks: wifi ? wifi.networks.values.slice().sort((a, b) =>
        (b.connected - a.connected) || (b.signalStrength - a.signalStrength)) : []
    property string asking: ""              // SSID whose password box is open

    // Scan while this page is shown. A Binding applies whenever the Wi-Fi device appears (it may not exist yet
    // when the page opens) and puts scannerEnabled back when the page is closed.
    Binding { target: page.wifi; property: "scannerEnabled"; value: true; when: page.wifi !== null }

    function signalIcon(s) { return s > 0.75 ? "wifi" : s > 0.5 ? "network_wifi_3_bar" : s > 0.25 ? "network_wifi_2_bar" : "network_wifi_1_bar"; }

    RowGroup {
        ToggleRow {
            settingId: "net.wifi"
            text: "Wi-Fi"
            subtext: !page.wifi ? "No Wi-Fi adapter found." : (Networking.wifiHardwareEnabled ? "Wireless on or off." : "Turned off by a hardware switch.")
            checked: Networking.wifiEnabled
            onToggled: v => Networking.wifiEnabled = v
        }
    }

    SectionHeader { visible: page.wifi !== null && Networking.wifiEnabled; text: page.networks.length ? "Available networks" : "Looking for networks…" }
    RowGroup {
        visible: page.wifi !== null && Networking.wifiEnabled
        // ScriptModel keeps each row alive when the sorted list is recomputed (signal strength changes constantly);
        // a bare array would rebuild every row, losing a half-typed password.
        Repeater {
            model: ScriptModel { values: Networking.wifiEnabled ? page.networks : []; objectProp: "name" }
            ConnectedRect {
                id: row
                required property var modelData
                required property int index
                readonly property bool secured: modelData.security !== WifiSecurityType.Open
                readonly property bool busy: modelData.state === ConnectionState.Connecting
                property string error: ""
                width: parent.width
                height: top.height + (page.asking === modelData.name ? 52 : 0) + (error ? 24 : 0)
                settingId: index === 0 ? "net.list" : ""
                color: modelData.connected ? Theme.secondaryContainer : Theme.surface

                Connections {                // show why a connection failed
                    target: row.modelData
                    function onConnectionFailed(reason) {
                        row.error = "Could not connect (" + ConnectionFailReason.toString(reason) + "). Use Forget to enter a new password.";
                    }
                    function onConnectedChanged() { if (row.modelData.connected) row.error = ""; }
                }

                Row {
                    id: top
                    height: 56; x: 16; spacing: 14
                    Icon { text: page.signalIcon(row.modelData.signalStrength); anchors.verticalCenter: parent.verticalCenter }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Label { text: row.modelData.name; width: 260; elide: Text.ElideRight }
                        Label { text: row.busy ? "Connecting…" : row.modelData.connected ? "Connected" : row.modelData.known ? "Saved" : row.secured ? "Secured" : "Open"
                                color: Theme.textDim; font.pixelSize: 12 }
                    }
                }
                Row {
                    anchors { right: parent.right; rightMargin: 16 }
                    y: 11; spacing: 6
                    Pill {   // connected -> Disconnect
                        visible: row.modelData.connected
                        implicitHeight: 34
                        Label { text: "Disconnect" }
                        onClicked: row.modelData.disconnect()
                    }
                    Pill {   // known (saved) -> Forget
                        visible: row.modelData.known && !row.modelData.connected
                        implicitHeight: 34
                        Label { text: "Forget" }
                        onClicked: row.modelData.forget()
                    }
                    Pill {   // not connected -> Connect (asks for a password if it's new and secured)
                        visible: !row.modelData.connected
                        implicitHeight: 34
                        color: Theme.accent
                        Label { text: "Connect"; color: Theme.onAccent }
                        onClicked: {
                            if (row.modelData.known || !row.secured) row.modelData.connect();
                            else page.asking = page.asking === row.modelData.name ? "" : row.modelData.name;
                        }
                    }
                }

                // Password box, shown under the row when needed.
                Row {
                    visible: page.asking === row.modelData.name
                    x: 56; y: 58; spacing: 8
                    TextBox {
                        id: pw
                        width: 300; secret: true
                        onAccepted: t => {
                            if (t === "" || !visible) return;
                            row.modelData.connectWithPsk(t);
                            pw.text = "";            // don't keep the password around
                            page.asking = "";
                        }
                    }
                    Label { text: "Press Enter"; color: Theme.textDim; anchors.verticalCenter: parent.verticalCenter }
                    onVisibleChanged: if (visible) pw.focusInput()
                }
                Label { visible: row.error !== ""; text: row.error; color: Theme.error; x: 56; y: row.height - 24; font.pixelSize: 12 }
            }
        }
    }
}
