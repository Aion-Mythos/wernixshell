// One notification: a popup, a cut block out of the rail (a solid red one when it is urgent), or a plain row in the control
// panel. A click does what the app set as its
// main action, else it shows the whole text.
// Reads from the live object `rec.n` when there is one (so updates show), else the saved copy.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.components
import qs.services

Item {
    id: card
    required property var rec
    property bool popup: false           // popup: closing hides it only; panel: removes it
    property bool heading: true          // carries the app's name and icon (in the panel only the newest of each app)
    property bool current: false         // the arrow keys are on it
    property bool expanded: false
    property bool gone: false            // the app has closed it: its buttons no longer work
    readonly property var n: gone ? null : rec.n ?? null   // a saved one has no `n`
    readonly property string summary: n?.summary ?? rec.summary
    // Apps send simple HTML; pictures in it are left out, so a message cannot load something from the internet.
    readonly property string body: (n?.body ?? rec.body).replace(/<img[^>]*>/gi, "").trim().replace(/\n/g, "<br>")
    readonly property string image: n?.image ?? rec.image
    readonly property string appIcon: (n?.appIcon ?? rec.appIcon).replace(/^file:\/\//, "")
                                      || (DesktopEntries.heuristicLookup(n?.desktopEntry || rec.appName)?.icon ?? "")
    readonly property bool replying: Notifs.replyCard === card
    readonly property var mainAction: n?.actions.find(a => a.identifier === "default") ?? null
    readonly property var buttons: n?.actions.filter(a => a.identifier !== "default") ?? []
    readonly property bool pressable: mainAction !== null || bodyText.truncated || expanded
    readonly property bool urgent: rec.urgency === NotificationUrgency.Critical
    property bool mirrored: false        // a popup at the right edge: its cuts go to the left
    readonly property int pad: popup ? 16 : 8
    readonly property color ink: popup && urgent ? Theme.c("onError") : current ? Theme.textOnAccent : Theme.text
    readonly property color dim: popup && urgent || current ? ink : Theme.textDim

    // Acting on it can close the notification and delete this card, so take the record first.
    function run(action) { const r = rec, wasPopup = popup; action.invoke(); Notifs.hidePopup(r); if (!wasPopup) Notifs.panelOpen = false; }
    function press() { if (mainAction) run(mainAction); else if (bodyText.truncated || expanded) expanded = !expanded; }
    function close() { if (popup) Notifs.hidePopup(rec); else Notifs.dismiss(rec); }

    onRecChanged: gone = false
    Connections { target: card.n; function onClosed() { card.gone = true; } }

    implicitHeight: Math.max(content.implicitHeight, picture.visible ? picture.height : 0) + pad * 2

    CutShape {
        visible: card.popup
        anchors.fill: parent
        fill: card.urgent ? Theme.error : Theme.panel
        topRight: card.mirrored ? 0 : 24; bottomRight: topRight; topLeft: card.mirrored ? 24 : 0; bottomLeft: topLeft
    }
    Rectangle { visible: !card.popup; anchors { fill: parent; leftMargin: -12; rightMargin: -12 } radius: Theme.radius(8)
                color: card.current ? Theme.accent : Qt.alpha(Theme.text, card.pressable && press.containsMouse ? 0.06 : 0) }
    MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: card.press() }

    // The notification's own picture if it has one, else the app's icon next to its name.
    Item {
        id: picture
        x: card.popup ? 20 : 0; y: card.pad + 2
        width: 40; height: 40
        visible: card.heading || photo.status === Image.Ready
        AppIcon { anchors.centerIn: parent; visible: !frame.visible; size: 36; iconName: card.appIcon; label: card.rec.appName || "?" }
        ClippingRectangle {
            id: frame
            anchors.fill: parent
            visible: photo.status === Image.Ready
            radius: Theme.radius(10); color: "transparent"
            Image { id: photo; anchors.fill: parent; source: card.image; fillMode: Image.PreserveAspectCrop; sourceSize { width: 80; height: 80 } asynchronous: true }
        }
    }

    Column {
        id: content
        x: card.popup ? 74 : 52; y: card.pad
        width: parent.width - x - (card.popup ? 24 : 0)
        spacing: 2

        AppHeading { visible: card.heading; width: parent.width - (card.popup ? 24 : 0); rec: card.rec; popup: card.popup; ink: card.ink; dim: card.dim }
        Item {
            width: parent.width; height: Math.max(title.height, 20)
            Label { id: title; width: parent.width - (card.popup ? 0 : when.width + 40); wrapMode: Text.Wrap; maximumLineCount: card.expanded ? 10 : 2; elide: Text.ElideRight
                    text: card.summary; textFormat: Text.PlainText; font.weight: Font.DemiBold; font.pixelSize: card.popup ? 15 : 13
                    color: card.urgent && !card.popup && !card.current ? Theme.error : card.ink }
            Label { id: when; visible: !card.popup; anchors { right: parent.right; rightMargin: 32 } height: 20
                    text: Notifs.since(card.rec); font.pixelSize: 12; color: card.dim }
        }
        Label {
            id: bodyText
            visible: card.body !== ""
            width: parent.width
            text: card.body; textFormat: Text.StyledText
            wrapMode: Text.Wrap; maximumLineCount: card.expanded ? (card.popup ? 14 : 100) : 3; elide: Text.ElideRight
            color: card.dim; linkColor: card.ink
            onLinkActivated: link => Qt.openUrlExternally(link)
        }

        // Buttons the app asked for (Open, Mark as read...) and an answer without opening the app, while it is still there.
        Item { visible: choices.visible || reply.visible; width: 1; height: 6 }
        Flow {
            id: choices
            visible: !card.replying && (card.buttons.length > 0 || (card.n?.hasInlineReply ?? false))
            width: parent.width
            spacing: 6
            TextButton { visible: card.n?.hasInlineReply ?? false; ink: card.ink; icon: "reply"; text: "Reply"; onClicked: { Notifs.replyCard = card; reply.focusInput(); } }
            Repeater {
                model: card.buttons
                TextButton {
                    required property var modelData
                    hold: modelData.identifier === "suspend"          // pbd's "Suspend now": a power action, so it is held
                    ink: card.ink; text: hold ? "Hold: " + modelData.text : modelData.text; onClicked: card.run(modelData)
                }
            }
        }
        TextBox {
            id: reply
            visible: card.replying
            width: parent.width
            placeholder: card.n?.inlineReplyPlaceholder || "Write a reply, Enter sends it"
            Keys.onEscapePressed: Notifs.replyCard = null
            // Sending can close the notification and delete this card, so take the record first.
            onEntered: text => {
                const r = card.rec;
                if (text.trim() === "" || !r.n) return;
                Notifs.replyCard = null;
                r.n.sendInlineReply(text);
                Notifs.hidePopup(r);
            }
        }
    }

    // Popup: hide. Panel: remove. The arrow keys reach it with Delete, so Tab skips it.
    TextButton {
        anchors { top: parent.top; topMargin: card.popup ? 16 : card.pad - 4 + (card.heading ? 30 : 0); right: parent.right; rightMargin: card.popup ? 20 : 0 }
        icon: "close"; tip: card.popup ? "Hide" : "Remove"; quiet: true; implicitHeight: 28; ink: card.dim; activeFocusOnTab: false
        onClicked: card.close()
    }

    // Auto-hide popups. Timer restarts per card; hovering pauses it.
    Timer {
        running: card.popup && interval > 0 && !hover.hovered && !card.replying
        interval: Notifs.timeoutMs(card.rec)
        onTriggered: Notifs.hidePopup(card.rec)
    }
    HoverHandler { id: hover }
}
