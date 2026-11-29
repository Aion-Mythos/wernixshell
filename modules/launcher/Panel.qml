// The launcher panel: search field, category chips, and the results (grid or list), plus the right-click menu.
// Keys: arrows move, Enter launches, Tab changes category, Esc clears then closes,
//       Menu key opens the app menu, Ctrl+F favourite, Ctrl+H hide, Ctrl+O open file location.
import QtQuick
import qs.components
import qs.config
import qs.services
import "../../utils/Rows.js" as Rows
import "../../utils/Categories.js" as Categories

Glass {
    id: panel
    width: 720
    radius: Theme.radius(30)
    tone: Theme.background; glassLevel: 0.88

    property string category: "All"
    property int current: 0                              // selected result (flat index)
    property int menuIndex: -1                           // result the app menu is open for, -1 = closed

    // Everything below is recomputed as you type, change category or the app list changes.
    readonly property var found: LauncherSearch.search(search.text, category)
    readonly property bool isApps: found.mode === "apps"
    readonly property int columns: isApps && Settings.launcher.view === "grid" ? 6 : 1
    readonly property var layout: Rows.build(found.sections, columns)
    readonly property var chipList: Categories.present(Apps.entries)
    readonly property real resultsMax: Math.max(Settings.launcher.maxShown * 52, 372)

    height: results.y + results.height + (results.count > 0 ? 10 : 0)
    Behavior on height { NumberAnimation { duration: Theme.dur(120); easing.type: Easing.OutCubic } }

    onLayoutChanged: { current = 0; menuIndex = -1; }

    // Called by the window each time the launcher opens. (An Item's own `visible` doesn't change when its window is
    // shown, so the window calls this.)
    function reset() {
        search.text = ""; category = "All"; current = 0; menuIndex = -1;
        search.focusInput();
    }
    function activate(i) {
        const it = layout.items[i];
        if (!it) return;
        LauncherState.open = false;
        it.run();
    }
    function entryAt(i) { return layout.items[i]?.entry ?? null; }

    // Show the menu for result `i`; (x, y) are panel coordinates, or the centre of the panel for the keyboard.
    property real menuX: 0
    property real menuY: 0
    function openMenu(i, x, y) {
        if (!entryAt(i)) return;                         // only apps have a menu
        current = i; menuIndex = i;
        menuX = Math.min(Math.max(8, x), panel.width - menu.width - 8);
        menuY = Math.min(Math.max(results.y, y), panel.height - menu.height - 8);
    }
    function runMenu(action) {
        const e = entryAt(menuIndex);
        menuIndex = -1;
        if (!e) return;
        if (action === "launch") activate(current);
        else if (action === "favourite") Apps.toggleFavourite(e.id);
        else if (action === "hide") Apps.hide(e.id);
        else if (action === "location") Apps.openLocation(e.id);
    }
    function nextCategory(step) {
        const all = ["All", ...chipList];
        category = all[(all.indexOf(category) + step + all.length) % all.length];
    }

    SearchField {
        id: search
        width: parent.width
        view: Settings.launcher.view
        showViewSwitch: panel.isApps
        onViewPicked: v => Settings.set("launcher", "view", v)
        onAccepted: panel.activate(panel.current)

        onKeyPressed: e => {
            const ctrl = e.modifiers & Qt.ControlModifier;
            e.accepted = true;
            if (e.key === Qt.Key_Down) panel.current = Rows.vertical(panel.layout.rows, panel.current, 1);
            else if (e.key === Qt.Key_Up) panel.current = Rows.vertical(panel.layout.rows, panel.current, -1);
            else if (e.key === Qt.Key_Right && panel.columns > 1 && text === "") panel.current = Math.min(panel.current + 1, panel.layout.items.length - 1);
            else if (e.key === Qt.Key_Left && panel.columns > 1 && text === "") panel.current = Math.max(panel.current - 1, 0);
            else if (e.key === Qt.Key_Tab) panel.nextCategory(1);
            else if (e.key === Qt.Key_Backtab) panel.nextCategory(-1);
            else if (e.key === Qt.Key_Escape) {
                if (panel.menuIndex >= 0) panel.menuIndex = -1;
                else if (text !== "" || panel.category !== "All") { text = ""; panel.category = "All"; }
                else LauncherState.open = false;
            }
            else if (e.key === Qt.Key_Menu) panel.openMenu(panel.current, panel.width / 2, results.y + 40);
            else if (ctrl && e.key === Qt.Key_F && panel.entryAt(panel.current)) Apps.toggleFavourite(panel.entryAt(panel.current).id);
            else if (ctrl && e.key === Qt.Key_H && panel.entryAt(panel.current)) Apps.hide(panel.entryAt(panel.current).id);
            else if (ctrl && e.key === Qt.Key_O && panel.entryAt(panel.current)) Apps.openLocation(panel.entryAt(panel.current).id);
            else e.accepted = false;                     // everything else is typing
        }
    }

    CategoryChips {
        id: chips
        visible: panel.isApps && panel.chipList.length > 1
        x: 18; y: search.height; width: parent.width - 36
        height: visible ? implicitHeight : 0
        categories: panel.chipList
        current: panel.category
        onPicked: c => panel.category = c
    }

    ResultsView {
        id: results
        x: 10
        y: search.height + (chips.visible ? chips.height + 10 : 4)
        width: parent.width - 20
        height: Math.min(contentHeight, panel.resultsMax)
        rows: panel.layout.rows
        columns: panel.columns
        current: panel.current
        onHovered: i => panel.current = i
        onActivated: i => panel.activate(i)
        onContextRequested: (i, x, y) => { const p = panel.mapFromItem(null, x, y); panel.openMenu(i, p.x, p.y); }

        // Keep the selected item on screen (and its section title when it is the first of its section).
        Connections {
            target: panel
            function onCurrentChanged() {
                const r = Rows.rowOf(panel.layout.rows, panel.current);
                if (r < 0) return;
                results.scrollToRow(panel.layout.rows[r - 1]?.type === "header" ? r - 1 : r);
            }
        }
    }

    Label {   // nothing found
        visible: results.count === 0
        x: 18; y: search.height + (chips.visible ? chips.height + 10 : 4) + 4
        text: panel.isApps ? "No apps found" : "Nothing here"
        color: Theme.textDim
    }

    // Closes the menu when you click anywhere else.
    MouseArea { anchors.fill: parent; visible: panel.menuIndex >= 0; z: 5; onClicked: panel.menuIndex = -1 }
    AppContextMenu {
        id: menu
        z: 6
        visible: panel.menuIndex >= 0
        x: panel.menuX; y: panel.menuY
        isFavourite: panel.entryAt(panel.menuIndex) ? Apps.isFavourite(panel.entryAt(panel.menuIndex).id) : false
        onPicked: a => panel.runMenu(a)
    }
}
