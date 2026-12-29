// What is in the control panel: the quick settings, the notifications by app, and at the bottom your name and the buttons for
// Capture, Settings and Power.
// Keys: the arrows move through the notifications, Enter opens one, Delete removes it, Tab goes to the switches, Escape closes
// a reply or a menu first, then the panel.
import QtQuick
import Quickshell
import qs.components
import qs.modules.popouts
import qs.services

FocusScope {
    id: panel
    Keys.onEscapePressed: if (quick.menu !== "") quick.fold(); else Notifs.panelOpen = false
    Component.onCompleted: list.forceActiveFocus()
    // The keyboard goes back to the list after a reply. To its content: the list itself would hand it on to the hidden reply field.
    Connections { target: Notifs; function onReplyCardChanged() { if (!Notifs.replyCard) list.contentItem.forceActiveFocus(); } }

    readonly property bool low: height < 800

    // The switches scroll when a menu makes them higher than the room there is; one notification always stays in sight.
    Flickable {
        id: top
        x: -12; width: parent.width + 24
        height: Math.min(contentHeight, panel.height - 230)
        contentHeight: quick.height
        interactive: contentHeight > height
        clip: interactive
        boundsBehavior: Flickable.StopAtBounds
        QuickSettings { id: quick; x: 12; width: panel.width; low: panel.low }
    }
    Label { id: title; anchors { top: top.bottom; topMargin: panel.low ? 12 : 28 } height: 32; text: "Notifications"; font.family: Theme.fontTitle; font.pixelSize: 22 }
    TextButton { visible: list.count > 0; anchors { right: parent.right; verticalCenter: title.verticalCenter } text: "Clear all"; onClicked: Notifs.clearAll() }

    // ListView only builds the rows on screen (cheap for long histories).
    ListView {
        id: list
        anchors { top: title.bottom; topMargin: 8; bottom: buttons.top; bottomMargin: 16; left: parent.left; right: parent.right; leftMargin: -12; rightMargin: -12 }
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        activeFocusOnTab: true
        currentIndex: -1                    // nothing is marked until you press an arrow
        highlightMoveDuration: Theme.dur(120)
        model: ScriptModel { values: Notifs.grouped.list; objectProp: "id" }
        delegate: Item {
            id: entry
            required property var modelData
            required property int index
            readonly property bool first: Notifs.grouped.first[modelData.appName] === modelData.id
            readonly property int gap: first && index > 0 ? 12 : 0         // space between two apps
            property alias card: card
            width: list.width; height: card.implicitHeight + gap
            NotifCard { id: card; x: 12; y: entry.gap; width: parent.width - 24; height: implicitHeight; rec: entry.modelData; heading: entry.first
                        current: list.activeFocus && entry.ListView.isCurrentItem }
        }
        Keys.onReturnPressed: currentItem?.card.press()
        Keys.onEnterPressed: currentItem?.card.press()
        Keys.onDeletePressed: currentItem?.card.close()

        Column {
            anchors.centerIn: parent
            visible: list.count === 0
            width: 260
            spacing: 6
            Icon { anchors.horizontalCenter: parent.horizontalCenter; text: Notifs.dnd ? "notifications_off" : "notifications"; size: 28; color: Theme.textDim }
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "No notifications"; font.pixelSize: 15 }
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: Theme.textDim
                    text: Notifs.dnd ? "Do not disturb is on. New ones come here without a popup." : "New ones stay here until you clear them." }
        }
    }

    Item {
        id: buttons
        anchors.bottom: parent.bottom
        width: parent.width - 24; height: 48                // clear of the cut corner
        Rectangle { width: parent.width; height: 1; color: Theme.surfaceTop }
        Column {
            x: 10; anchors { bottom: parent.bottom }
            Label { text: Quickshell.env("USER"); font.weight: Font.DemiBold }
            Label { visible: SystemStats.uptime !== ""; text: "Up " + SystemStats.uptime; font.pixelSize: 12; color: Theme.textDim }
        }
        Row {
            anchors { right: parent.right; bottom: parent.bottom }
            spacing: 2
            Repeater {
                model: [{ icon: "capture", text: "Capture", open: () => Capture.toggle() },
                        { icon: "settings", text: "Settings", open: () => SettingsState.open = true },
                        { icon: "power_settings_new", text: "Power", open: () => SessionState.open = true }]
                TextButton {
                    required property var modelData
                    width: 40; implicitHeight: 36; quiet: true
                    icon: modelData.icon; tip: modelData.text
                    onClicked: { Notifs.panelOpen = false; modelData.open(); }
                }
            }
        }
    }
}
