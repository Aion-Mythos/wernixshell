// The rail of the Settings window, solid accent like the shell's: the search field on top, then the pages in groups
// (Appearance, Desktop, System, Security, About). The selected page is an inverted block.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: nav
    signal searchAccepted()
    function focusSearch() { search.focusInput(); }
    color: Qt.alpha(Theme.accent, Theme.barFill.a)

    HoverHandler { onHoveredChanged: SettingsState.navHover = hovered }
    SettingsSearchBox { id: search; x: 12; y: 14; width: parent.width - 24; onAccepted: nav.searchAccepted() }

    // Up and Down with the pointer over the sidebar step through the pages (Home and End jump to the first and last).
    function step(d) { SettingsState.query = ""; SettingsState.page = Math.max(0, Math.min(SettingsIndex.pages.length - 1, SettingsState.page + d)); }
    Shortcut { enabled: SettingsState.navHover && SettingsState.menu === null; sequence: "Down"; onActivated: nav.step(1) }
    Shortcut { enabled: SettingsState.navHover && SettingsState.menu === null; sequence: "Up"; onActivated: nav.step(-1) }
    Shortcut { enabled: SettingsState.navHover && SettingsState.menu === null; sequence: "Home"; onActivated: nav.step(-100) }
    Shortcut { enabled: SettingsState.navHover && SettingsState.menu === null; sequence: "End"; onActivated: nav.step(100) }

    Flickable {
        id: navList
        anchors { top: search.bottom; topMargin: 6; bottom: parent.bottom; left: parent.left; right: parent.right }
        contentHeight: list.height + 16
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        // Keep the selected page in view when the window is short.
        Connections {
            target: SettingsState
            function onPageChanged() { navList.contentY = Math.max(0, Math.min(navList.contentHeight - navList.height, SettingsState.page * 38 + 30 - navList.height / 2)); }
        }

        Column {
            id: list
            x: 12; width: parent.width - 12
            spacing: 2

            Repeater {
                model: SettingsIndex.pages
                Column {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property bool groupStart: index === 0 || SettingsIndex.pages[index - 1].category !== modelData.category
                    width: list.width
                    spacing: 2

                    Label { visible: entry.groupStart; width: parent.width; height: entry.groupStart ? 30 : 0; leftPadding: 14; verticalAlignment: Text.AlignBottom; bottomPadding: 6
                            text: SettingsIndex.categories[entry.modelData.category] ?? ""; color: Qt.alpha(Theme.textOnAccent, 0.8); font.pixelSize: 12; font.weight: Font.Bold }
                    NavItem {
                        width: entry.width
                        page: entry.modelData
                        index: entry.index
                        // The selection hides while you are looking at search results.
                        current: entry.index === SettingsState.page && SettingsState.query === ""
                        onClicked: { SettingsState.query = ""; SettingsState.page = entry.index; }
                    }
                }
            }
        }
    }
}
