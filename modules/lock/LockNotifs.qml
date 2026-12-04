// Notifications card: how many are waiting. (Notification privacy is added in the next change.)
import QtQuick
import qs.components
import qs.config
import qs.services

LockTile {
    id: card
    property bool preview: false
    readonly property int count: preview ? 3 : Notifs.history.length
    visible: Settings.lock.widgetNotifs && (preview || count > 0)
    width: 230; height: 120; radius: 30; tintAmount: 0.14

    Icon { id: glyph; x: 24; anchors.verticalCenter: parent.verticalCenter; text: Notifs.dnd ? "notifications_off" : "notifications"; size: 34; color: Theme.accent }
    Column {
        anchors { left: glyph.right; leftMargin: 16; verticalCenter: parent.verticalCenter }
        Label { text: card.count; font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 36 }
        Label { text: card.count === 1 ? "notification" : "notifications"; color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 13 }
    }
}
