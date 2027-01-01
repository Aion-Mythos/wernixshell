// Settings > Network: the VPN connections with a switch each, and adding one from a file.
import QtQuick
import QtQuick.Dialogs
import Quickshell
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

Column {
    id: section
    width: parent?.width ?? 400
    readonly property var last: Vpn.imported
    readonly property string added: Vpn.list.find(v => v.uuid === last?.uuid)?.name ?? "The connection"
    Component.onDestruction: Vpn.imported = null

    FileDialog {
        id: dialog
        title: "Add a VPN"
        currentFolder: Paths.url(Paths.home)
        nameFilters: ["WireGuard and OpenVPN files (*.conf *.ovpn)", "All files (*)"]
        onAccepted: Vpn.importFile(decodeURIComponent(String(selectedFile).replace(/^file:\/\//, "")))
    }

    SectionHeader { text: "VPN" }
    RowGroup {
        footer: !Vpn.running || !Vpn.any ? ""
              : "Passwords are asked for by the password prompt of your desktop, such as nm-applet. Without one, save the password in the connection."
                + (Vpn.list.some(v => v.wireguard) ? " WireGuard counts as connected as soon as it is set up here; it does not tell whether the other side answers." : "")
        InfoRow { visible: !Vpn.running; label: Vpn.available ? "NetworkManager is not running" : "NetworkManager is not installed"; subtext: "VPN connections are kept by it." }
        ActionRow {
            settingId: "net.vpn"
            visible: Vpn.running
            label: "Add a VPN from a file"
            subtext: "A WireGuard .conf or an OpenVPN .ovpn file. It is added switched off, and commands in the file are never run."
            buttonText: Vpn.importing ? "Adding…" : "Choose"
            onActivated: if (!Vpn.importing) dialog.open()
        }
        InfoRow { visible: (section.last?.error ?? "") !== ""; label: "Nothing was added"; subtext: section.last?.error ?? "" }
        InfoRow {
            visible: (section.last?.uuid ?? "") !== ""
            label: "Added: " + section.added
            subtext: section.last?.stays ? "It may connect by itself: it could not be switched off for good, nor removed again. Remove it below, or ask who looks after this computer."
                   : "It is off. Switch it on below."
        }
        InfoRow {
            visible: (section.last?.commands?.length ?? 0) > 0
            label: "The commands in its file were left out"
            subtext: (section.last?.commands ?? []).join(", ") + ": NetworkManager does not run them. If one of them blocks traffic while the VPN is off (a kill switch), that protection is missing here."
        }
        Repeater {
            model: ScriptModel { values: Vpn.list; objectProp: "uuid" }
            VpnTile { fresh: modelData.uuid === section.last?.uuid }
        }
        ActionRow {
            visible: Vpn.running && Vpn.editor
            label: "Change one, or set up another kind"
            subtext: "Servers, user names and saved passwords, in NetworkManager's own editor."
            buttonText: "Open"
            onActivated: Vpn.edit()
        }
        InfoRow { visible: Vpn.running && !Vpn.editor; label: "Change one, or set up another kind"
                  subtext: "Install nm-connection-editor to do that in a window." }
    }
}
