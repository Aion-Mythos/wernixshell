// The Settings window: a normal (floating) Wayland window in two parts: a 240 px accent rail (search and the pages, in
// groups) and the content column, which slides sub-pages in from the right.
import QtQuick
import Quickshell
import qs.modules.settings.rows    // unused here, but it makes Quickshell register the row types: pages are loaded by path, so nothing else imports them
import qs.components
import qs.config
import qs.services

FloatingWindow {
    id: win
    visible: SettingsState.open
    onVisibleChanged: if (!Theme.beginner) SettingsState.open = visible      // closing it updates the state; a layout switch does not
    title: "Wernix Settings"
    implicitWidth: 1120; implicitHeight: 760
    color: Theme.panel

    // Everything scales up with the window: a big or full-screen window shows a bigger sidebar, text and rows
    // instead of the same small ones. 1.0 at the default size, at most 2.0.
    Item {
        id: ui
        readonly property real s: Math.max(1, Math.min(2, Math.min(win.width / 1120, win.height / 760)))
        width: win.width / s; height: win.height / s
        scale: s
        transformOrigin: Item.TopLeft
        Binding { target: SettingsState; property: "uiScale"; value: ui.s }

        SettingsNav {
            id: nav
            width: 240; height: parent.height
            onSearchAccepted: results.openFirst()
        }

        // Content: the search results while you type, otherwise the selected page.
        Item {
            anchors { left: nav.right; right: parent.right; top: parent.top; bottom: parent.bottom }
            clip: true
            PageHost {
                anchors.fill: parent
                visible: SettingsState.query === ""
            }
            SearchResults { id: results; anchors.fill: parent; visible: SettingsState.query !== "" }
        }

        // Close, in the corner: the window has no title bar of its own under Hyprland.
        Item {
            id: close
            anchors { top: parent.top; right: parent.right; margins: 8 }
            width: 28; height: 28
            activeFocusOnTab: true
            Keys.onReturnPressed: SettingsState.open = false
            Keys.onSpacePressed: SettingsState.open = false
            CutShape { anchors.fill: parent; topRight: 8; bottomLeft: 8; fill: closeHover.hovered ? Theme.accent : Theme.surfaceTop }
            Icon { anchors.centerIn: parent; text: "close"; size: 18; color: closeHover.hovered ? Theme.textOnAccent : Theme.text }
            FocusRing { active: close.activeFocus; inset: -3 }
            HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: SettingsState.open = false }
        }
    }

    // Drop-down menus are drawn here, above everything.
    SettingsMenu { anchors.fill: parent; z: 100 }

    // The Undo toast for the last change.
    SettingsUndo { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 } z: 90 }

    // Ctrl+F jumps to the search box; Esc closes a menu, then clears the search, then goes back one sub-page; Alt+Left goes back too.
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
    Shortcut { sequence: "Alt+Left"; enabled: SettingsState.subPages.length > 0 && SettingsState.query === ""; onActivated: SettingsState.popPage() }
}
