// One network in the Wi-Fi menu. A click connects or disconnects; a new secured network asks for its password under the line.
import QtQuick
import Quickshell.Networking
import qs.components
import qs.services
import "../../utils/Devices.js" as Devices

Column {
    id: row
    required property var modelData
    readonly property var network: modelData
    property bool asking: false
    property string error
    readonly property bool secured: network.security !== WifiSecurityType.Open && network.security !== WifiSecurityType.Owe
    readonly property bool busy: network.state === ConnectionState.Connecting
    signal ask(bool open)
    signal reached()                         // the keyboard came to it: the list scrolls there

    Connections {
        target: row.network
        function onConnectionFailed(reason) {
            const password = row.secured && (reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout);
            row.error = password ? "Wrong password. Try again." : "Could not connect.";
            if (password) row.ask(true);
        }
        function onConnectedChanged() { if (row.network.connected) row.error = ""; }
    }

    PopoutRow {
        id: line
        width: parent.width
        icon: Devices.signalIcon(row.network.signalStrength); text: row.network.name
        locked: row.secured; checked: row.network.connected
        note: row.busy ? "Connecting…" : row.network.connected ? "Connected" : row.network.known ? "Saved" : ""
        action: row.busy ? "" : row.network.connected ? "Disconnect" : row.asking ? "Cancel" : "Connect"
        onActiveFocusChanged: if (activeFocus) row.reached()
        onClicked: {
            if (row.busy) return;
            if (row.asking) row.ask(false);
            else if (row.network.connected) row.network.disconnect();
            else if (row.network.known || !row.secured) { row.error = ""; row.network.connect(); }
            else row.ask(true);
        }
    }
    Label { visible: row.error !== ""; x: 44; width: parent.width - x - 12; height: 24; text: row.error; elide: Text.ElideRight; color: Theme.error }
    Item {
        visible: row.asking
        width: parent.width; height: 40
        TextBox {
            id: field
            x: 44; width: parent.width - x - 12
            secret: true; placeholder: "Password, Enter connects"
            Keys.onEscapePressed: { text = ""; row.ask(false); line.forceActiveFocus(); }
            onEntered: password => {
                if (password === "") return;
                row.error = "";
                row.network.connectWithPsk(password);
                text = "";                   // do not keep it around
                line.forceActiveFocus();
                row.ask(false);
            }
        }
        onVisibleChanged: if (visible) { field.focusInput(); Qt.callLater(row.reached); }
    }
}
