// A device on the Phone page: what it is, how it stands, and the buttons for it. A device that wants to pair, or that was
// asked to, shows the key to compare with the one on its own screen.
import QtQuick
import qs.components
import qs.services

ConnectedRect {
    id: row
    required property var device
    readonly property bool free: Phone.busy === ""
    readonly property string failed: Phone.failures[device.id] ?? ""
    readonly property string about: device.pairing !== "" && device.key === "" ? "It gives no key to compare, so this cannot be checked."
        : device.pairing === "asked" ? "Wants to pair. Accept only if it shows the same key."
        : device.pairing === "waiting" ? "Now accept on the device, if it shows the same key."
        : device.paired ? Phone.status(device)
        : failed !== "" ? "Pairing did not work: " + failed : "Not paired"
    width: parent?.width ?? 400
    height: Math.max(60, texts.implicitHeight + 24)

    Icon { id: sign; x: 16; anchors.verticalCenter: parent.verticalCenter; text: Phone.icon(row.device.type) }
    Column {
        id: texts
        anchors { left: sign.right; leftMargin: 14; right: buttons.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 2
        Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: row.device.name }
        Label { width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; font.pixelSize: 12; text: row.about
                color: row.failed !== "" && !row.device.paired && row.device.pairing === "" ? Theme.error : Theme.textDim }
        Label { visible: row.device.key !== ""; topPadding: 4; textFormat: Text.PlainText; font { family: Theme.fontMono; pixelSize: 22; weight: Font.DemiBold }
                text: row.device.key; Accessible.name: "Key " + text.split("").join(" ") }
    }
    Row {
        id: buttons
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 6
        enabled: row.free
        SettingsButton { visible: row.device.pairing === "asked"; text: "Refuse"; onClicked: Phone.reply(row.device, false) }
        SettingsButton { visible: row.device.pairing === "asked" && row.device.key !== ""; text: "Accept"; kind: "primary"; onClicked: Phone.reply(row.device, true) }
        SettingsButton { visible: row.device.pairing === "waiting"; text: "Cancel"; onClicked: Phone.reply(row.device, false) }
        SettingsButton { visible: row.device.pairing === "" && row.device.paired; text: "Unpair"; kind: "destructive"; hold: true; onClicked: Phone.unpair(row.device) }
        SettingsButton { visible: row.device.pairing === "" && !row.device.paired; text: "Pair"; onClicked: Phone.pair(row.device) }
    }
}
