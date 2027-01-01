// The box on the Phone page that sends files: a button that opens the file chooser, or drop them on it. "Send files" in
// the phone's popout and in Quick comes here too, as the file chooser needs a window.
import QtQuick
import QtQuick.Dialogs
import qs.components
import qs.services

ConnectedRect {
    id: box
    readonly property var phone: Phone.current
    settingId: "phone.send"
    width: parent?.width ?? 400
    height: 60
    color: drop.containsDrag ? Qt.alpha(Theme.accent, 0.18) : grouped ? "transparent" : Theme.surface

    // The phone it was opened for. The files go to that one or nowhere.
    property string toId: ""
    property string toName: ""
    function ask() {
        Phone.wantsFiles = false;
        if (!box.phone) return;
        toId = box.phone.id; toName = box.phone.name;
        dialog.open();
    }
    // The window has to be there first.
    Timer { id: soon; interval: 350; onTriggered: if (Phone.wantsFiles && box.phone?.can.send) box.ask() }
    Component.onCompleted: soon.start()
    Component.onDestruction: Phone.wantsFiles = false
    Connections { target: Phone; function onPickFiles() { soon.restart(); } }
    FileDialog {
        id: dialog
        title: "Send files to " + box.toName
        fileMode: FileDialog.OpenFiles
        currentFolder: Paths.url(Paths.home)
        onAccepted: Phone.sendTo(box.toId, box.toName, selectedFiles)
    }

    Icon { id: sign; x: 16; anchors.verticalCenter: parent.verticalCenter; text: "send" }
    Column {
        anchors { left: sign.right; leftMargin: 14; right: button.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 2
        Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: "Send files to " + (box.phone?.name ?? "the phone") }
        Label { width: parent.width; elide: Text.ElideRight; font.pixelSize: 12; color: Theme.textDim; text: "Choose them, or drop them here." }
    }
    SettingsButton { id: button; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: "Choose"; onClicked: box.ask() }
    DropArea { id: drop; anchors.fill: parent; onDropped: d => { if (box.phone && d.hasUrls) Phone.send(box.phone, d.urls); } }
}
