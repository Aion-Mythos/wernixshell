// The drives you can take out: how full each is, and lines to open or eject it.
import QtQuick
import qs.components
import qs.services

Column {
    width: 300
    spacing: 24
    Component.onCompleted: Drives.refresh()
    Repeater {
        model: Drives.list
        Column {
            id: drive
            required property var modelData
            readonly property bool leaving: Drives.busy && Drives.leaving === modelData.path
            function gb(text) { return text.replace(/([A-Z])$/, " $1B"); }        // "57.3G"
            width: parent.width
            spacing: 8
            Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: drive.modelData.name; font.family: Theme.fontTitle; font.pixelSize: 22 }
            Label { width: parent.width; elide: Text.ElideRight; color: Theme.textDim
                    text: drive.modelData.free !== "" ? drive.gb(drive.modelData.free) + " free of " + drive.gb(drive.modelData.size) : drive.gb(drive.modelData.size) + ", not in use" }
            SolidBar { visible: drive.modelData.free !== ""; width: parent.width; value: drive.modelData.used; fill: value > 0.9 ? Theme.error : Theme.accent }
            Column {
                width: parent.width
                PopoutRow { visible: drive.modelData.main !== ""; enabled: !drive.leaving; icon: "folder_open"; text: "Open"; onClicked: { Drives.open(drive.modelData); PopoutState.close(); } }
                PopoutRow { enabled: !drive.leaving; icon: "eject"; text: drive.leaving ? "Ejecting…" : "Eject"; onClicked: Drives.eject(drive.modelData) }
            }
        }
    }
}
