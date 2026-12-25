// The first line of a notification: the app's name. In the control panel it stands once above all messages of the app, with
// a button that shows or hides the older ones and one that clears them; in a popup it has the time, once that says something.
import QtQuick
import qs.components
import qs.services

Item {
    id: head
    required property var rec
    property bool popup: false
    property color ink: Theme.text
    property color dim: Theme.textDim
    readonly property string app: rec.appName
    readonly property int count: popup ? 1 : Notifs.grouped.count[app] ?? 0
    readonly property bool opened: Notifs.openedApps.includes(app)
    height: 28

    Label { anchors.verticalCenter: parent.verticalCenter; width: parent.width - side.width - 8; elide: Text.ElideRight
            text: head.app || "Unknown app"; textFormat: Text.PlainText; font.weight: head.popup ? Font.Normal : Font.DemiBold
            font.pixelSize: head.popup ? 13 : 15; color: head.popup ? head.dim : head.ink }
    Row {
        id: side
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        Label { visible: head.popup && text !== "now"; text: Notifs.since(head.rec); font.pixelSize: 12; color: head.dim }
        TextButton {
            visible: head.count > 1
            quiet: true; implicitHeight: 28; ink: head.dim
            text: head.opened ? "Show less" : "Show " + (head.count - 1) + " more"
            onClicked: Notifs.toggleApp(head.app)
        }
        TextButton {
            visible: head.count > 1
            quiet: true; implicitHeight: 28; ink: head.dim
            text: "Clear"; tip: "Clear all from " + head.app
            onClicked: Notifs.dismissApp(head.app)
        }
    }
}
