// One VPN connection in Settings > Network: its state, a switch, and Remove, which asks first.
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

ConnectedRect {
    id: row
    required property var modelData
    property bool fresh: false               // just added from a file
    property bool asking: false              // whether to remove it
    readonly property string state: modelData.state
    readonly property string error: Vpn.errors[modelData.uuid] ?? ""
    readonly property string kind: modelData.wireguard ? "WireGuard" : "VPN"

    function ask() {
        if (!modelData.wireguard) Vpn.look(modelData.uuid);
        asking = true; keep.forceActiveFocus();
    }
    onHeightChanged: if (asking) SettingsState.currentPage?.reveal(row)

    width: parent?.width ?? 400
    height: Math.max(56, words.height + 20) + (asking ? question.height + 16 : 0)
    clip: true

    Icon { x: 16; y: (words.height + 20 - height) / 2 + words.y - 10; text: "key"; size: 22; color: row.state === "on" ? Theme.accent : Theme.text }
    Column {
        id: words
        x: 56; y: 10; width: side.x - x - 12
        spacing: 2
        Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: row.modelData.name }
        Label { width: parent.width; elide: Text.ElideRight; color: Theme.textDim; font.pixelSize: 12
                text: row.kind + ", " + (({ on: "connected", connecting: "connecting…", ending: "disconnecting…" })[row.state] ?? (row.fresh ? "added, off" : "off")) + (row.modelData.external ? ", by another program" : "") }
        Label { visible: row.error !== ""; width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; text: row.error; color: Theme.error; font.pixelSize: 12 }
    }
    Row {
        id: side
        anchors { right: parent.right; rightMargin: 16 }
        y: words.y + (words.height - height) / 2; spacing: 12
        SettingsButton {
            id: remove
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.asking && !row.modelData.external
            text: "Remove"
            Accessible.name: "Remove " + row.modelData.name
            onClicked: row.ask()
        }
        Toggle {
            id: flip
            anchors.verticalCenter: parent.verticalCenter
            checked: row.state === "on" || row.state === "connecting"
            activeFocusOnTab: true
            Accessible.role: Accessible.CheckBox
            Accessible.name: row.modelData.name
            Accessible.checked: checked
            Accessible.onPressAction: Vpn.flip(row.modelData.uuid)
            Keys.onReturnPressed: Vpn.flip(row.modelData.uuid)
            Keys.onEnterPressed: Vpn.flip(row.modelData.uuid)
            Keys.onSpacePressed: Vpn.flip(row.modelData.uuid)
            onToggled: Vpn.flip(row.modelData.uuid)
            FocusRing { active: flip.activeFocus; inset: -4 }
        }
    }
    Column {
        id: question
        visible: row.asking
        x: 56; y: Math.max(56, words.height + 20); width: parent.width - x - 16
        spacing: 10
        Label { width: parent.width; wrapMode: Text.Wrap; 
                text: "Remove this connection? Its " + (row.modelData.wireguard ? "keys" : "settings and saved passwords") + " go with it, so you need its file or details to add it again."
                    + (Vpn.keeps[row.modelData.uuid] ? " Its key files stay in ~/.cert/nm-openvpn." : "") }
        Row {
            spacing: 10
            SettingsButton { text: "Remove"; icon: "delete"; kind: "destructive"; onClicked: { row.asking = false; Vpn.remove(row.modelData.uuid); } }
            SettingsButton { id: keep; text: "Keep"; onClicked: { row.asking = false; remove.forceActiveFocus(); } }
        }
    }
}
