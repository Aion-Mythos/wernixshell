// The Settings window of the Beginner layout: a search box on top, a tile for each category, and inside a category its
// pages. The pages themselves are the same files the Ricer's Dream window shows.
import QtQuick
import Quickshell
import qs.components
import qs.modules.beginner
import qs.modules.notifications
import qs.modules.settings
import qs.modules.settings.rows    // unused here, but it makes Quickshell register the row types: pages are loaded by path
import qs.services
import "../../utils/Layout.js" as Layout

FloatingWindow {
    id: win
    visible: SettingsState.open
    onVisibleChanged: if (Theme.beginner) SettingsState.open = visible      // closing it updates the state; a layout switch does not
    title: "Wernix Settings"
    implicitWidth: 1000; implicitHeight: 700
    color: Theme.panel

    readonly property var groups: Layout.groups(SettingsIndex.pages.map(p => p.file))
    readonly property var group: groups.find(g => g.pages.includes(SettingsIndex.pages[SettingsState.page].file)) ?? groups[0]
    readonly property bool searching: SettingsState.query !== ""

    function back() {
        if (SettingsState.menu) SettingsState.closeMenu();
        else if (SettingsState.query !== "") SettingsState.query = "";
        else if (SettingsState.subPages.length > 0 && !SettingsState.atHome) SettingsState.popPage();
        else SettingsState.atHome = true;
    }

    Item {
        id: ui
        readonly property real s: Math.max(1, Math.min(2, Math.min(win.width / 1000, win.height / 700)))
        width: win.width / s; height: win.height / s
        scale: s
        transformOrigin: Item.TopLeft
        Binding { target: SettingsState; property: "uiScale"; value: ui.s }

        Rectangle {
            id: header
            width: parent.width; height: 66
            color: Qt.alpha(Theme.accent, Theme.barFill.a)
            TextButton {
                id: backButton
                x: 12; anchors.verticalCenter: parent.verticalCenter
                width: 40; implicitHeight: 38; quiet: true; ink: Theme.textOnAccent
                icon: SettingsState.atHome && !win.searching ? "settings" : "arrow_back"
                tip: "Back"
                onClicked: win.back()
            }
            SettingsSearchBox {
                id: search
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(460, parent.width - 160); x: (parent.width - width) / 2
                onAccepted: results.openFirst()
            }
            TextButton {
                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                width: 40; implicitHeight: 38; quiet: true; ink: Theme.textOnAccent
                icon: "close"; tip: "Close"
                onClicked: SettingsState.open = false
            }
        }

        Item {
            anchors { top: header.bottom; bottom: parent.bottom; left: parent.left; right: parent.right }
            clip: true
            Flickable {
                anchors.fill: parent
                visible: SettingsState.atHome && !win.searching
                contentHeight: tiles.height + 48
                boundsBehavior: Flickable.StopAtBounds
                Grid {
                    id: tiles
                    readonly property int across: parent.width >= 860 ? 3 : 2
                    width: Math.min(900, ui.width - 48)
                    x: (ui.width - width) / 2; y: 24
                    columns: across; spacing: 12
                    Repeater {
                        model: win.groups
                        CategoryTile {
                            required property var modelData
                            width: (tiles.width - tiles.spacing * (tiles.across - 1)) / tiles.across
                            icon: modelData.icon; name: modelData.name
                            about: modelData.pages.map(f => SettingsIndex.pageOf(f).name).join(", ")
                            onClicked: SettingsState.show(modelData.pages[0])
                        }
                    }
                }
            }
            CategoryPages {
                anchors.fill: parent
                visible: !SettingsState.atHome && !win.searching
                group: win.group
            }
            SearchResults { id: results; anchors.fill: parent; visible: win.searching }
        }
    }

    SettingsMenu { anchors.fill: parent; z: 100 }
    SettingsUndo { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 } z: 90 }

    Shortcut { sequence: "Ctrl+F"; onActivated: search.focusInput() }
    Shortcut { sequence: "Escape"; enabled: SettingsState.menu !== null || win.searching || !SettingsState.atHome; onActivated: win.back() }
    Shortcut { sequence: "Alt+Left"; enabled: !SettingsState.atHome; onActivated: win.back() }
}
