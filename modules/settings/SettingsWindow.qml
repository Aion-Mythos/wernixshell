// The Settings window: a normal (floating) Wayland window with a sidebar (search + grouped pages) and the current page.
import QtQuick
import Quickshell
import qs.modules.settings.rows    // unused here, but it makes Quickshell register the row types: pages are loaded by path, so nothing else imports them
import qs.config
import qs.services

FloatingWindow {
    id: win
    visible: SettingsState.open
    onVisibleChanged: SettingsState.open = visible      // closing the window with its X updates the state
    title: "Wernix Settings"
    implicitWidth: 1120; implicitHeight: 760
    color: Theme.panel                                  // follows Style > Panel transparency

    // Everything scales up with the window: a big or full-screen window shows a bigger sidebar, text and tiles
    // instead of the same small ones. 1.0 at the default size, at most 2.0.
    Item {
        id: ui
        readonly property real s: Math.max(1, Math.min(2, Math.min(win.width / 1120, win.height / 760)))
        width: win.width / s; height: win.height / s
        scale: s
        transformOrigin: Item.TopLeft
        Binding { target: SettingsState; property: "uiScale"; value: ui.s }
        // The sidebar and the page sit in one block that is centred and never wider than 1500 px, so a full-screen
        // window does not leave a big empty gap between them.
        Item {
            id: frame
            width: Math.min(parent.width - 40, 1500); height: parent.height
            x: (parent.width - width) / 2
            SettingsNav {
                id: nav
                x: 0; y: 20
                width: 320; height: parent.height - 40
                onSearchAccepted: results.openFirst()
            }

            // Page area: the search results while you type, otherwise the selected page.
            Item {
                anchors { left: nav.right; leftMargin: 28; right: parent.right; rightMargin: 4; top: parent.top; topMargin: 26; bottom: parent.bottom; bottomMargin: 8 }
                PageHost {
                    anchors.fill: parent
                    visible: SettingsState.query === ""
                }
                SearchResults { id: results; anchors.fill: parent; visible: SettingsState.query !== "" }
            }
        }
    }

    // Drop-down menus are drawn here, above everything.
    SettingsMenu { anchors.fill: parent; z: 100 }

    // The Undo toast for the last change.
    SettingsUndo { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 } z: 90 }

    // Ctrl+F jumps to the search box; Esc closes a menu, then clears the search, then goes back one sub-page.
    Shortcut { sequence: "Ctrl+F"; onActivated: nav.focusSearch() }
    Shortcut {
        sequence: "Escape"
        enabled: SettingsState.menu !== null || SettingsState.query !== "" || SettingsState.subPages.length > 0
        onActivated: {
            if (SettingsState.menu) SettingsState.closeMenu();
            else if (SettingsState.query !== "") SettingsState.query = "";
            else SettingsState.popPage();
        }
    }
}
