// What the content area shows while the search box has text: matching settings as tiles, each with the page it lives
// on. Click one (or press Enter in the box for the first) to jump there; the setting flashes.
import QtQuick
import qs.components
import qs.services

Item {
    id: results
    readonly property var found: SettingsIndex.search(SettingsState.query)
    function openFirst() { if (found.length) SettingsState.openEntry(found[0]); }

    Label { id: title; text: "Search results"; font.pixelSize: 26; font.weight: Font.DemiBold }
    Label {
        y: 38
        text: found.length ? found.length + (found.length === 1 ? " setting" : " settings") + " match “" + SettingsState.query + "”"
                           : "No setting matches “" + SettingsState.query + "”. Try another word."
        color: Theme.textDim; font.pixelSize: 13
    }

    ListView {
        y: 74
        width: Math.min(680, parent.width - 20); height: parent.height - 74
        x: (parent.width - width) / 2
        spacing: 3
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: results.found
        delegate: ConnectedRect {
            id: hit
            required property var modelData
            required property int index
            width: ListView.view.width; height: 78
            interactive: true
            first: index === 0
            last: index === results.found.length - 1
            onClicked: SettingsState.openEntry(hit.modelData)

            Row {
                anchors { fill: parent; leftMargin: 14 }
                spacing: 14
                Rectangle {
                    width: 38; height: 38; radius: 19; anchors.verticalCenter: parent.verticalCenter
                    color: Theme.secondaryContainer
                    Icon { anchors.centerIn: parent; text: SettingsIndex.pageOf(hit.modelData.page).icon; size: 20; color: Theme.onSecondaryContainer }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Label { text: hit.modelData.title; font.pixelSize: 14 }
                    Label { text: hit.modelData.crumb; color: Theme.accent; font.pixelSize: 11; opacity: 0.9 }
                    Label { text: hit.modelData.description; color: Theme.textDim; font.pixelSize: 12 }
                }
            }
            Rectangle {   // outline on the one Enter will open
                anchors.fill: parent; color: "transparent"; visible: hit.index === 0
                topLeftRadius: hit.topLeftRadius; topRightRadius: hit.topRightRadius
                bottomLeftRadius: hit.bottomLeftRadius; bottomRightRadius: hit.bottomRightRadius
                border { width: 1; color: Theme.accent }
            }
        }
    }
}
