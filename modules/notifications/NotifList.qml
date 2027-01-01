// The notifications by app, newest first, and what stands there when there are none. The drawer of the bell and the Beginner
// flyout show it. Keys: arrows move, Enter opens one, Delete removes it.
import QtQuick
import Quickshell
import qs.components
import qs.services

// ListView only builds the rows on screen (cheap for long histories).
ListView {
    id: list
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
