// Your phone: its battery and signal, and what it lets you do. With several phones, a list to choose from comes first.
import QtQuick
import qs.components
import qs.services

Column {
    id: col
    readonly property var phone: Phone.current
    readonly property bool here: phone?.reachable ?? false
    readonly property bool low: here && phone.charge >= 0 && phone.charge <= 15 && !phone.charging
    function can(what) { return here && phone.can[what]; }
    width: 300
    spacing: 0

    Column {
        visible: names.count > 0
        width: parent.width
        bottomPadding: 20
        Repeater {
            id: names
            // By name, so that a row does not move when a phone comes into reach.
            model: Phone.phones.length > 1 || col.phone === null ? [...Phone.phones].sort((a, b) => a.name.localeCompare(b.name) || (a.id < b.id ? -1 : 1)) : []
            PopoutRow {
                required property var modelData
                icon: Phone.icon(modelData.type); text: modelData.name; checked: modelData.id === col.phone?.id
                note: !modelData.reachable ? "Out of reach" : modelData.charge >= 0 ? modelData.charge + "%" : ""
                onClicked: Phone.picked = modelData.id
            }
        }
    }

    Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; font.family: Theme.fontTitle; font.pixelSize: 22
            text: col.phone?.name ?? "Phone" }
    Item { width: 1; height: 4 }
    Label { width: parent.width; wrapMode: Text.WordWrap; textFormat: Text.PlainText; color: col.low ? Theme.error : Theme.textDim
            text: col.phone ? Phone.status(col.phone) : Phone.asked && !Phone.state.running ? "KDE Connect stopped, so there is no link to the phone." : Phone.phones.length > 0 ? "It is not paired any more." : "Looking for the phone…" }
    Item { width: 1; height: 12; visible: bar.visible }
    SolidBar { id: bar; visible: col.here && col.phone.charge >= 0; width: parent.width; value: (col.phone?.charge ?? 0) / 100; fill: col.low ? Theme.error : Theme.accent }
    Label { visible: col.phone !== null && !col.here; topPadding: 8; width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim
            text: "It comes back by itself when both are on the same network." }
    Item { width: 1; height: 16 }

    PopoutRow { visible: col.can("ring"); enabled: Phone.busy === ""; icon: "volume_up"; text: "Ring it"; onClicked: Phone.ring(col.phone) }
    PopoutRow { visible: col.can("send"); enabled: Phone.busy === ""; icon: "send"; text: "Send files"; onClicked: Phone.chooseFiles() }
    PopoutRow { visible: col.can("clipboard"); enabled: Phone.busy === ""; icon: "content_paste"; text: "Send the clipboard"; onClicked: Phone.clipboard(col.phone) }
    PopoutRow { visible: col.can("browse"); enabled: Phone.busy === ""; icon: "folder_open"; text: Phone.busy === "browse" ? "Opening its files…" : "Browse its files"; onClicked: Phone.browse(col.phone) }
    PopoutRow { visible: col.phone === null && Phone.asked && !Phone.state.running; icon: "restart_alt"; text: "Start it again"; onClicked: Phone.refresh(true) }
    PopoutRow { icon: "settings"; text: "Phone settings"; onClicked: PopoutState.openSettings("PhonePage") }
}
