// State of the Settings window: open or not, which page (and sub-pages), the search text, the open drop-down menu and
// the setting to flash after a search.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    property bool open: false
    property int page: 0               // index into SettingsIndex.pages
    property var subPages: []          // page files pushed on top of the page, e.g. ["pages/WallpaperPicker.qml"]
    property string query: ""          // text in the search box
    property string highlight: ""      // id of the setting to flash after jumping to it from a search result
    property bool navHover: false      // the pointer is over the sidebar: arrow keys move between pages instead of scrolling one
    // Surface roles of the Settings window, so every row, card and sidebar draws from the same ones. The cards sit one
    // step above the page in dark themes and one step lighter (the "lowest" surface) in light ones, like libadwaita's boxed lists.
    readonly property color cardFill: Qt.alpha(Theme.themeMode === "light" ? Theme.surfaceLowest : Theme.surface, Theme.opacity)
    readonly property color sidebarFill: Qt.alpha(Theme.themeMode === "light" ? Theme.surface : Theme.surfaceLowest, Theme.opacity)
    readonly property color popoverFill: Theme.themeMode === "light" ? Theme.surfaceLowest : Theme.surfaceHigh      // drop-down menus: opaque, one step above the cards
    property var menu: null            // the drop-down that is open: { owner, x, y, w, options, current, pick }
    // Tiles register themselves here by settingId, so a page can scroll to the one being highlighted.
    // (A plain object: nobody binds to it, they look tiles up when needed.)
    property var rows: ({})
    property var labels: ({})              // "group.key" -> the name of the row that edits it (for the undo toast)
    property var currentPage: null         // the PageBase on screen, so scripts can scroll it

    onPageChanged: { subPages = []; menu = null; }

    function toggle() { open = !open; }
    function pushPage(source) { subPages = [...subPages, source]; }
    function popPage() { subPages = subPages.slice(0, -1); }
    function openEntry(entry) {             // open the page of a search result and flash its tile
        query = "";
        page = SettingsIndex.pageIndex(entry.page);
        if (entry.sub) pushPage(entry.sub);       // some settings live on a sub-page of their page
        highlight = entry.id;
        highlightTimer.restart();
    }
    Timer { id: highlightTimer; interval: 2200; onTriggered: SettingsState.highlight = "" }

    // Drop-down menus: a row calls openMenu; the window draws it (SettingsMenu) and calls `pick(value)` on choice.
    property real uiScale: 1                 // set by the Settings window: how much it scales its content up
    function openMenu(owner, options, current, pick) {
        const p = owner.mapToItem(null, 0, owner.height + 4);   // null = the window, where the menu layer lives
        menu = { owner: owner, x: p.x, y: p.y, w: owner.width * uiScale, h: owner.height * uiScale, options: options, current: current, pick: pick };
    }
    function closeMenu() { menu = null; }

    // qs -c wernixshell ipc call settings toggle
    IpcHandler {
        target: "settings"
        function toggle(): void { SettingsState.toggle(); }
        function openPage(index: int): void { SettingsState.page = index; SettingsState.open = true; }
        function search(text: string): void { SettingsState.query = text; }                // type into the search box (for testing)
        function push(source: string): void { SettingsState.pushPage(source); }          // e.g. "pages/Wallpapers.qml"
        function scrollBy(dy: int): void { SettingsState.currentPage?.scrollBy(dy); }                // scroll the page (for testing)
        function activate(id: string): void { SettingsState.rows[id]?.activated?.(); }           // press an action row by its settingId (for testing)
        function openRow(id: string): void { SettingsState.rows[id]?.open?.(); }          // open a drop-down row by its settingId (for testing)
        // For scripts: qs -c wernixshell ipc call settings set theme name nord
        // The value is read as JSON when possible (true, 7), otherwise as plain text.
        function set(group: string, key: string, value: string): void {
            let v = value;
            try { v = JSON.parse(value); } catch (e) {}
            Settings.set(group, key, v);
        }
    }
}
