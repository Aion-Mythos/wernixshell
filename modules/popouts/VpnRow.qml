// One connection in the VPN menu. A click connects or disconnects it; what went wrong stands under it.
import QtQuick
import qs.components
import qs.services

Column {
    id: row
    required property var modelData
    readonly property string error: Vpn.errors[modelData.uuid] ?? ""
    signal reached()                         // the keyboard came to it: the list scrolls there

    PopoutRow {
        width: parent.width
        icon: "key"; text: row.modelData.name; checked: row.modelData.state === "on"
        note: ({ on: "Connected", connecting: "Connecting…", ending: "Disconnecting…" })[row.modelData.state] ?? ""
        action: ({ on: "Disconnect", connecting: "Cancel", off: "Connect" })[row.modelData.state] ?? ""
        onActiveFocusChanged: if (activeFocus) row.reached()
        onClicked: Vpn.flip(row.modelData.uuid)
    }
    Label { visible: row.error !== ""; x: 44; width: parent.width - x - 12; bottomPadding: 8; text: row.error; wrapMode: Text.Wrap; textFormat: Text.PlainText; color: Theme.error; font.pixelSize: 12 }
}
