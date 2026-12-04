// The left column: the search box and the pages, grouped by category (Appearance, Connectivity, Shell, About).
import QtQuick
import qs.components
import qs.services

Item {
    id: nav
    signal searchAccepted()
    function focusSearch() { search.focusInput(); }

    HoverHandler { onHoveredChanged: SettingsState.navHover = hovered }
    SettingsSearchBox { id: search; width: parent.width; onAccepted: nav.searchAccepted() }

    // Up and Down with the pointer over the sidebar step through the pages (Home and End jump to the first and last).
    function step(d) { SettingsState.query = ""; SettingsState.page = Math.max(0, Math.min(SettingsIndex.pages.length - 1, SettingsState.page + d)); }
    Shortcut { enabled: SettingsState.navHover && SettingsState.menu === null; sequence: "Down"; onActivated: nav.step(1) }
    Shortcut { enabled: SettingsState.navHover && SettingsState.menu === null; sequence: "Up"; onActivated: nav.step(-1) }
    Shortcut { enabled: SettingsState.navHover && SettingsState.menu === null; sequence: "Home"; onActivated: nav.step(-100) }
    Shortcut { enabled: SettingsState.navHover && SettingsState.menu === null; sequence: "End"; onActivated: nav.step(100) }

    Flickable {
        id: navList
        anchors { top: search.bottom; topMargin: 16; bottom: parent.bottom; left: parent.left; right: parent.right }
        contentHeight: list.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        // Keep the selected page in view when the window is short.
        Connections {
            target: SettingsState
            function onPageChanged() { navList.contentY = Math.max(0, Math.min(navList.contentHeight - navList.height, SettingsState.page * 62 + 30 - navList.height / 2)); }
        }

        Column {
            id: list
            width: parent.width
            spacing: 3

            Repeater {
                model: SettingsIndex.pages
                Column {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property bool groupStart: index === 0 || SettingsIndex.pages[index - 1].category !== modelData.category
                    readonly property bool groupEnd: index === SettingsIndex.pages.length - 1 || SettingsIndex.pages[index + 1].category !== modelData.category
                    width: list.width

                    Label { visible: entry.groupStart; width: parent.width; height: entry.groupStart ? 30 : 0; leftPadding: 10; verticalAlignment: Text.AlignBottom; bottomPadding: 4
                            text: SettingsIndex.categories[entry.modelData.category] ?? ""; color: Theme.textDim; font.pixelSize: 12; font.weight: Font.Medium; font.letterSpacing: 0.4 }
                    NavItem {
                        width: entry.width
                        page: entry.modelData
                        index: entry.index
                        groupStart: entry.groupStart
                        groupEnd: entry.groupEnd
                        // The selection hides while you are looking at search results.
                        current: entry.index === SettingsState.page && SettingsState.query === ""
                        onClicked: { SettingsState.query = ""; SettingsState.page = entry.index; }
                    }
                }
            }
        }
    }
}
