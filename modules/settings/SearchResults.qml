// What the content area shows while the search box has text: matching settings as rows, each with the page
// (and sub-page) it lives on. Click one (or press Enter in the box for the first) to open that page or sub-page; the row flashes.
import QtQuick
import qs.components
import qs.services

Item {
    id: results
    readonly property var found: SettingsIndex.search(SettingsState.query)
    readonly property real columnWidth: Math.min(740, width - 64)
    function openFirst() { if (found.length) SettingsState.openEntry(found[0]); }

    PageHeader {
        id: header
        x: (parent.width - results.columnWidth) / 2; width: results.columnWidth
        title: "Search results"
        subtitle: found.length ? found.length + (found.length === 1 ? " setting" : " settings") + " match “" + SettingsState.query + "”"
                               : ""
    }
    StatusPage {
        visible: found.length === 0
        y: header.height + 40; width: parent.width
        icon: "search"; title: "No results"
        description: "Nothing matches “" + SettingsState.query + "”. Try another word."
    }

    Flickable {
        visible: found.length > 0
        y: header.height; width: parent.width; height: parent.height - y
        contentHeight: card.height + 48
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Item {
            id: card
            x: (parent.width - results.columnWidth) / 2; width: results.columnWidth; height: list.height
            Column {
                id: list
                width: parent.width
                Repeater {
                    model: results.found
                    ConnectedRect {
                        id: hit
                        required property var modelData
                        required property int index
                        grouped: true
                        width: list.width; height: 68
                        interactive: true
                        first: index === 0
                        last: index === results.found.length - 1
                        onClicked: SettingsState.openEntry(hit.modelData)
                        // The first hit is what Enter opens: it is the selected one.
                        readonly property bool picked: index === 0
                        readonly property color ink: picked ? Theme.textOnAccent : Theme.text
                        readonly property color dim: picked ? Theme.textOnAccent : Theme.textDim
                        color: picked ? Theme.accent : "transparent"

                        Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; text: SettingsIndex.pageOf(hit.modelData.page).icon; size: 22; color: hit.dim }
                        Column {
                            x: 54; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 54 - 40
                            spacing: 1
                            Label { text: hit.modelData.title; font.pixelSize: 13; color: hit.ink; width: parent.width; elide: Text.ElideRight }
                            Label { text: hit.modelData.description; color: hit.dim; font.pixelSize: 12; width: parent.width; elide: Text.ElideRight }
                            Label { text: hit.modelData.crumb; color: hit.dim; font.pixelSize: 11; width: parent.width; elide: Text.ElideRight }
                        }
                        Icon { visible: hit.index === 0; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                               text: "navigate_next"; size: 20; color: hit.ink }
                    }
                }
            }
        }
    }
}
