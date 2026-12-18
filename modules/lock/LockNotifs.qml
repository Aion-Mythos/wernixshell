// Notifications card. What it shows is Settings > Lock Screen > Notification privacy:
//   hidden   no card at all
//   count    only how many are waiting
//   previews the app and title of the latest ones (message text is never shown)
import QtQuick
import qs.components
import qs.config
import qs.services

LockTile {
    id: card
    property bool preview: false
    readonly property string privacy: Settings.lock.notifPrivacy
    readonly property int count: preview ? 3 : Notifs.history.length
    readonly property var latest: preview ? [{ appName: "Messages", summary: "Dinner at eight?" }, { appName: "Calendar", summary: "Review at 10:30" }]
                                          : Notifs.history.slice(0, 3)
    visible: Settings.lock.widgetNotifs && privacy !== "hidden" && (preview || count > 0)
    width: privacy === "previews" ? 420 : 230; height: 120; radius: 30; tintAmount: 0.14

    Icon { id: glyph; x: 24; anchors.verticalCenter: parent.verticalCenter; text: Notifs.dnd ? "notifications_off" : "notifications"; size: 34; color: Theme.accent }
    Column {
        visible: card.privacy !== "previews"
        anchors { left: glyph.right; leftMargin: 16; verticalCenter: parent.verticalCenter }
        Label { text: card.count; font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 36 }
        Label { text: card.count === 1 ? "notification" : "notifications"; color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 13 }
    }
    Column {
        visible: card.privacy === "previews"
        anchors { left: glyph.right; leftMargin: 16; right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
        spacing: 4
        Label { text: card.count + (card.count === 1 ? " notification" : " notifications"); color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 12; font.letterSpacing: 1 }
        Repeater {
            model: card.latest
            Label { required property var modelData; width: parent.width; elide: Text.ElideRight; font.family: Theme.fontSub; font.pixelSize: 15
                    text: modelData.appName + "  ·  " + modelData.summary }
        }
    }
}
