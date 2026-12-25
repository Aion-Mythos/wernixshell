// Today's time per app as bars, the longest first. Off until you turn it on here or in Settings.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

Column {
    id: box
    readonly property int most: Math.max(1, Math.floor((height - 30) / 38))      // as many as fit
    readonly property bool counting: Settings.work.usage
    Item {
        width: parent.width; height: 30
        Label { anchors.verticalCenter: parent.verticalCenter; text: "App time today"; font.pixelSize: 15; font.weight: Font.DemiBold }
        Label { anchors { right: parent.right; verticalCenter: parent.verticalCenter } visible: box.counting && Usage.today.length > 0; text: Usage.words(Usage.total); color: Theme.textDim }
    }
    Item {
        visible: !box.counting
        width: parent.width; height: 32
        Label { anchors.verticalCenter: parent.verticalCenter; text: "Not counted"; color: Theme.textDim }
        Pill {
            id: start
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            color: Theme.surfaceHigh; implicitHeight: 32
            border { width: activeFocus ? 2 : 0; color: Theme.accent }
            activeFocusOnTab: true
            Keys.onReturnPressed: clicked()
            Keys.onEnterPressed: clicked()
            Label { text: "Count app time" }
            onClicked: Settings.set("work", "usage", true)
        }
    }
    Label { visible: box.counting && Usage.today.length === 0; height: 24; text: "Nothing yet today"; color: Theme.textDim }
    Repeater {
        model: box.counting ? Usage.today.slice(0, box.most) : []
        Item {
            required property var modelData
            width: box.width; height: 38
            Label { anchors { left: parent.left; right: time.left; rightMargin: 8 } height: 24; elide: Text.ElideRight; textFormat: Text.PlainText
                    text: DesktopEntries.heuristicLookup(modelData.app)?.name ?? modelData.app }
            Label { id: time; anchors.right: parent.right; height: 24; text: Usage.words(modelData.seconds); color: Theme.textDim }
            Rectangle { y: 24; width: parent.width; height: 6; color: Theme.surfaceHigh }
            Rectangle { y: 24; height: 6; color: Theme.textDim; width: Math.max(6, parent.width * modelData.seconds / Math.max(1, Usage.today[0]?.seconds ?? 1)) }
        }
    }
}
