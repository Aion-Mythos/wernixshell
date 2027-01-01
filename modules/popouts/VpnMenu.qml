// The VPN menu in the control panel, like the Wi-Fi one: every VPN connection with its state, and a way to their settings.
import QtQuick
import Quickshell
import qs.components
import qs.services

CutShape {
    id: menu
    implicitHeight: list.height + 16
    fill: Theme.surface; bottomRight: 20

    Column {
        id: list
        y: 8; x: 8; width: parent.width - 16
        ListView {
            id: view
            width: parent.width; height: Math.min(contentHeight, 240)      // six rows
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: Vpn.list; objectProp: "uuid" }
            delegate: VpnRow {
                required property int index
                width: view.width
                onReached: view.positionViewAtIndex(index, ListView.Contain)
            }
        }
        PopoutRow {
            icon: "settings"; text: "All VPN settings"
            onClicked: { PopoutState.openSettings("Network"); SettingsState.openEntry(SettingsIndex.entries.find(e => e.id === "net.vpn")); }
        }
    }
}
