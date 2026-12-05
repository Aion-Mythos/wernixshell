// The strip that stays at the top of every Lock Screen page: the live preview (the real lock surface, shrunk) and
// the controls that drive it. It never takes less than 256 px for the controls, so their text does not wrap one word per line.
import QtQuick
import qs.components
import qs.services

Item {
    id: strip
    readonly property alias preview: lockPreview
    implicitHeight: 180

    LockPreview { id: lockPreview; anchors { left: parent.left; top: parent.top } width: 320; height: 180 }
    Column {
        anchors { left: lockPreview.right; leftMargin: 20; top: parent.top; right: parent.right }
        spacing: 10
        Label { text: "Preview"; color: Theme.textDim; font.pixelSize: 13; font.weight: Font.DemiBold }
        Segmented {
            options: [{ value: "welcome", label: "Welcome" }, { value: "password", label: "Password" }, { value: "saver", label: "Saver" }]
            current: lockPreview.mode; onPicked: v => lockPreview.mode = v
        }
        Flow {
            width: parent.width; spacing: 8
            Repeater {
                model: [{ id: "lock", icon: "lock", text: "Replay lock-in" }, { id: "unlock", icon: "key", text: "Play unlock" }, { id: "wrong", icon: "error", text: "Wrong password" }]
                SettingsButton {
                    required property var modelData
                    text: modelData.text; icon: modelData.icon
                    onClicked: modelData.id === "lock" ? lockPreview.replayLock() : modelData.id === "unlock" ? lockPreview.playUnlock() : lockPreview.wrongPassword()
                }
            }
        }
        Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 12
                text: "A scaled copy of the real lock screen. Nothing here locks or unlocks anything." }
    }
}
