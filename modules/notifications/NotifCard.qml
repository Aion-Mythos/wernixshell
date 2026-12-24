// One notification, used both for popups and in the history panel.
// Reads from the live object `rec.n` when there is one (so updates show), else the saved copy.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.components
import qs.services

Glass {
    id: card
    required property var rec
    property bool popup: false           // popup: closing hides it only; panel: removes it
    readonly property var n: rec.n
    readonly property string summary: n?.summary ?? rec.summary
    readonly property string body: n?.body ?? rec.body
    readonly property string image: n?.image ?? rec.image
    readonly property string appIcon: n?.appIcon ?? rec.appIcon
    // Resolved icon file ("" when the theme has no such icon, so we show the bell glyph instead of a broken-image box).
    readonly property string iconSrc: appIcon === "" ? "" : appIcon.startsWith("/") ? appIcon : Quickshell.iconPath(appIcon, true)
    readonly property bool critical: rec.urgency === NotificationUrgency.Critical

    width: 360
    implicitHeight: content.implicitHeight + 24
    radius: Theme.radius(24)
    tone: critical ? Qt.alpha(Theme.error, 0.35) : Theme.surface        // an urgent one is tinted red
    border.color: critical ? Theme.error : Qt.alpha(Theme.text, 0.10)

    Row {
        id: content
        x: 12; y: 12
        width: parent.width - 24
        spacing: 12

        // Picture: the notification's image if any, else the app icon, else a bell glyph.
        Item {
            width: 40; height: 40
            Image {
                anchors.fill: parent
                visible: card.image !== ""
                source: card.image
                fillMode: Image.PreserveAspectCrop
            }
            IconImage {
                anchors.fill: parent
                visible: card.image === "" && card.iconSrc !== ""
                source: card.iconSrc
            }
            Icon { anchors.centerIn: parent; visible: card.image === "" && card.iconSrc === ""; text: "notifications"; size: 28 }
        }

        Column {
            width: parent.width - 52 - 24
            spacing: 4

            Row {
                width: parent.width
                Label {
                    text: rec.appName + "  ·  " + Qt.formatDateTime(new Date(rec.time), "HH:mm")
                    color: Theme.textDim; font.pixelSize: 11
                    width: parent.width
                    elide: Text.ElideRight
                }
            }
            Label { text: card.summary; width: parent.width; font.weight: Font.DemiBold; font.pixelSize: 13; wrapMode: Text.Wrap }
            Label {
                visible: card.body !== ""
                text: card.body; width: parent.width
                textFormat: Text.StyledText      // apps send simple HTML (<b>, <i>, <a>)
                wrapMode: Text.Wrap; maximumLineCount: card.popup ? 4 : 8; elide: Text.ElideRight
                color: Theme.textDim
                onLinkActivated: link => Qt.openUrlExternally(link)
            }

            // Buttons the app asked for (Reply, Open, ...). Only while the notification is live.
            Flow {
                width: parent.width
                spacing: 6
                visible: (card.n?.actions?.length ?? 0) > 0
                Repeater {
                    model: card.n?.actions ?? []
                    Rectangle {
                        required property var modelData
                        width: actionText.implicitWidth + 20; height: 26; radius: Theme.radius(8)
                        color: Theme.surfaceHigh
                        Label { id: actionText; anchors.centerIn: parent; text: modelData.text; color: Theme.accent }
                        MouseArea {
                            anchors.fill: parent
                            // invoke() can close the notification and delete this button, so take the record first.
                            onClicked: { const r = card.rec; modelData.invoke(); Notifs.hidePopup(r); }
                        }
                    }
                }
            }
        }
    }

    // Close button: popup = hide, panel = delete.
    Icon {
        anchors { top: parent.top; right: parent.right; margins: 8 }
        text: "close"; size: 16; color: Theme.textDim
        MouseArea {
            anchors { fill: parent; margins: -4 }
            onClicked: card.popup ? Notifs.hidePopup(card.rec) : Notifs.dismiss(card.rec)
        }
    }

    // Auto-hide popups. Timer restarts per card; hovering pauses it.
    Timer {
        running: card.popup && interval > 0 && !hover.hovered
        interval: Notifs.timeoutMs(card.rec)
        onTriggered: Notifs.hidePopup(card.rec)
    }
    HoverHandler { id: hover }
}
