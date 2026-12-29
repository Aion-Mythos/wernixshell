// The launcher panel, filling its drawer: the large search text, one of three bodies (home, all apps, ranked results) and
// a bottom line. A menu of actions lies over it when asked for.
// Keys: arrows move, Enter opens or switches, Ctrl+Enter opens a new window, Tab (or Right at the end of the text) shows
//       actions, Ctrl+A all apps, Ctrl+Left/Right category, Ctrl+F favourite, Ctrl+H hide, Ctrl+O file location, Esc back.
import QtQuick
import qs.components
import qs.config
import qs.services
import "../../utils/LaunchRank.js" as Rank

Item {
    id: panel

    property bool allView: false
    property string category: "All"
    property int current: 0
    property string keyHeld: ""                  // the session action Enter is held on
    onCurrentChanged: keyHeld = ""
    Connections { target: LauncherState; function onOpenChanged() { panel.keyHeld = ""; } }

    readonly property string mode: search.text !== "" ? "results" : allView ? "all" : "home"
    readonly property var homeApps: mode === "home" ? LauncherSearch.homeApps(12) : []
    readonly property var homeWindows: mode === "home" ? LauncherSearch.homeWindows() : []
    readonly property var allApps: mode === "all" ? LauncherSearch.allApps(category) : []
    readonly property var results: mode === "results" ? LauncherSearch.search(search.text) : []
    readonly property var items: mode === "home" ? homeWindows.concat(homeApps) : mode === "all" ? allApps : results
    readonly property var selected: items[current] ?? null

    // Start from the top for new text or another view; when only the list changes (a window title), stay put.
    readonly property string place: mode + "|" + search.text + "|" + category
    onPlaceChanged: { keyHeld = ""; current = 0; menu.close(); settle.restart(); }
    onItemsChanged: if (current >= items.length) current = Math.max(0, items.length - 1)

    // Called by the window each time the launcher opens.
    function reset() {
        search.text = ""; allView = false; category = "All"; current = 0; menu.close();
        search.focusInput();
        settle.restart();
    }
    // The panel slides in under a resting pointer; that must not take the selection.
    function point(i) { if (!settle.running) current = i; }
    Timer { id: settle; interval: 350 }
    // Session actions are not run from here: their row (or Enter) has to be held, see ResultItem.
    function activate(item, fresh) { if (item && item.kind !== "action") LauncherSearch.activate(item, fresh); }
    function step(dx, dy) {
        const parts = mode === "home" ? [{ n: homeWindows.length, cols: 1 }, { n: homeApps.length, cols: 4 }]
                    : [{ n: items.length, cols: mode === "all" ? all.columns : 1 }];
        current = Rank.move(parts, current, dx, dy);
    }
    function nextCategory(by) {
        const list = ["All", ...LauncherSearch.categories()];
        category = list[(list.indexOf(category) + by + list.length) % list.length];
    }

    // Everything you can do with one item.
    function actionsFor(item) {
        const e = item.entry;
        const act = (icon, text, run, hint) => ({ icon, text, run, hint: hint ?? "" });
        const out = item.windows.map((w, i) => act("open_in_new", "Switch to " + w.title, () => LauncherSearch.focusWindow(w), i ? "" : "Enter"));
        if (item.windows.length) {
            const w = item.windows[0];
            out.push(act(w.floating ? "grid_view" : "select_window", w.floating ? "Tile window" : "Make floating", () => LauncherSearch.toggleFloating(w)));
            for (const ws of LauncherSearch.workspaces()) {
                if (!ws.special && ws.name !== w.ws)
                    out.push(act("navigate_next", "Move to workspace " + ws.name, () => LauncherSearch.moveWindow(w, ws)));
            }
            out.push(act("close", "Close window", () => LauncherSearch.closeWindow(w)));
        }
        if (!e) return out;
        const open = run => () => { LauncherState.open = false; run(); };
        out.push(act(item.windows.length ? "add" : "play_arrow", item.windows.length ? "New window" : "Open",
                     open(() => Apps.launch(e)), item.windows.length ? "Ctrl+Enter" : "Enter"));
        // our own "New window" covers the app's, when it runs
        for (const a of e.actions) if (!item.windows.length || a.name.toLowerCase() !== "new window") out.push(act("navigate_next", a.name, open(() => Apps.launch(e, a))));
        out.push(act("star", Apps.isFavourite(e.id) ? "Remove from favourites" : "Add to favourites", () => Apps.toggleFavourite(e.id), "Ctrl+F"));
        out.push(act("visibility_off", "Hide from launcher", () => Apps.hide(e.id), "Ctrl+H"));
        out.push(act("folder_open", "Open file location", open(() => Apps.openLocation(e.id)), "Ctrl+O"));
        return out;
    }
    // At (x, y) in the window for the mouse; beside the top of the list for the keyboard.
    function openMenu(index, x, y) {
        const item = items[index];
        if (!item || item.kind === "action" || item.kind === "calc") return;
        current = index;
        menu.actions = actionsFor(item);
        menu.current = 0;
        const p = x === undefined ? Qt.point(width - menu.width - 8, search.height + 12) : mapFromItem(null, x, y);
        menu.x = Math.min(Math.max(8, p.x), width - menu.width - 8);
        menu.y = Math.min(Math.max(8, p.y), height - menu.height - 8);
    }
    function runMenu(index) {
        const a = menu.actions[index];
        menu.close();
        if (a) a.run();
    }

    function keys(e) {
        const ctrl = e.modifiers & Qt.ControlModifier, key = e.key;
        const enter = key === Qt.Key_Return || key === Qt.Key_Enter;
        e.accepted = true;
        if (menu.visible) {
            if (key === Qt.Key_Down) menu.current = Math.min(menu.current + 1, menu.actions.length - 1);
            else if (key === Qt.Key_Up) menu.current = Math.max(menu.current - 1, 0);
            else if (enter) runMenu(menu.current);
            else if (key === Qt.Key_Escape || key === Qt.Key_Left || key === Qt.Key_Tab || key === Qt.Key_Backtab) menu.close();
            else { menu.close(); e.accepted = false; }
            return;
        }
        const entry = selected?.entry;
        if (enter && selected?.kind === "action") { if (!e.isAutoRepeat) keyHeld = selected.key; }
        else if (enter) activate(selected, ctrl);
        else if (ctrl && key === Qt.Key_A) { search.text = ""; allView = !allView; }
        else if (ctrl && mode === "all" && (key === Qt.Key_Left || key === Qt.Key_Right)) nextCategory(key === Qt.Key_Right ? 1 : -1);
        else if (key === Qt.Key_Down) step(0, 1);
        else if (key === Qt.Key_Up) step(0, -1);
        else if (key === Qt.Key_Right && mode !== "results") step(1, 0);
        else if (key === Qt.Key_Left && mode !== "results") step(-1, 0);
        else if (key === Qt.Key_Tab || key === Qt.Key_Menu || (key === Qt.Key_Right && search.atEnd)) openMenu(current);
        else if (key === Qt.Key_Backtab) return;
        else if (key === Qt.Key_Escape) {
            if (search.text !== "") search.text = "";
            else if (allView) { allView = false; category = "All"; }
            else LauncherState.open = false;
        }
        else if (ctrl && key === Qt.Key_F && entry) Apps.toggleFavourite(entry.id);
        else if (ctrl && key === Qt.Key_H && entry) Apps.hide(entry.id);
        else if (ctrl && key === Qt.Key_O && entry) { LauncherState.open = false; Apps.openLocation(entry.id); }
        else e.accepted = false;                     // everything else is typing
    }

    MouseArea { anchors.fill: parent }               // clicks on the panel's empty parts do not close it

    SearchField {
        id: search
        width: parent.width
        view: Settings.launcher.view
        showViewSwitch: panel.mode === "all"
        onViewPicked: v => Settings.set("launcher", "view", v)
        onKeyPressed: e => panel.keys(e)
        onKeyReleased: e => { if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !e.isAutoRepeat) panel.keyHeld = ""; }
        onTypingChanged: panel.keyHeld = ""
    }

    Item {
        id: body
        y: search.height + 20
        width: parent.width
        height: parent.height - y - 56

        HomeView {
            anchors.fill: parent
            visible: panel.mode === "home"
            apps: panel.homeApps
            windows: panel.homeWindows
            current: panel.current
            onActivated: item => panel.activate(item, false)
            onHovered: i => panel.point(i)
            onMenuRequested: (i, x, y) => panel.openMenu(i, x, y)
        }
        AllView {
            id: all
            anchors.fill: parent
            visible: panel.mode === "all"
            apps: panel.allApps
            categories: panel.mode === "all" ? LauncherSearch.categories() : []
            category: panel.category
            grid: Settings.launcher.view === "grid"
            current: panel.current
            onCategoryPicked: c => panel.category = c
            onPicked: i => panel.current = i
            onActivated: (item, fresh) => panel.activate(item, fresh)
            onHovered: i => panel.point(i)
            onMenuRequested: (i, x, y) => panel.openMenu(i, x, y)
        }
        ListView {
            id: list
            anchors.fill: parent
            visible: panel.mode === "results"
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            snapMode: ListView.SnapToItem
            model: panel.results
            currentIndex: panel.current
            highlightMoveDuration: 0
            spacing: 2
            delegate: ResultItem {
                required property var modelData
                required property int index
                item: modelData
                width: list.width
                selected: index === panel.current
                keyDown: LauncherState.open && panel.keyHeld === item.key
                onActivated: panel.activate(item, false)
                onConfirmed: LauncherSearch.activate(item, false)
                onNewWindow: panel.activate(item, true)
                onHovered: panel.point(index)
                onMenuRequested: (x, y) => panel.openMenu(index, x, y)
            }
        }
        Label {
            visible: panel.mode === "results" && panel.results.length === 0
            width: parent.width; y: 8
            text: "No app or window matches. Press Alt+Space to search files and the web."
            wrapMode: Text.Wrap; font.pixelSize: 15
            color: Theme.textDim
        }
    }

    Item {
        y: panel.height - height
        width: parent.width; height: 40
        LauncherButton {
            id: back
            anchors.verticalCenter: parent.verticalCenter
            icon: panel.mode === "home" ? "apps" : "arrow_back"
            text: panel.mode === "home" ? "All apps" : "Back"
            key: panel.mode === "home" ? "Ctrl+A" : "Esc"
            onClicked: {
                const open = panel.mode === "home";
                search.text = ""; panel.allView = open; panel.category = "All";
                search.focusInput();
            }
        }
        Label {     // what the keys do with the selected item
            anchors { left: back.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter }
            horizontalAlignment: Text.AlignRight; wrapMode: Text.Wrap
            color: Theme.textDim; font.pixelSize: 13
            text: {
                const it = panel.selected;
                if (!it) return "";
                if (it.kind === "calc") return "Enter copies";
                if (it.kind === "action") return "Hold Enter to run it";
                if (it.kind === "window") return "Enter switches to it, Tab for actions";
                return it.windows.length ? "Enter switches, Ctrl+Enter opens a new one, Tab for actions" : "Enter opens it, Tab for actions";
            }
        }
    }

    // Closes the menu when you click anywhere else.
    MouseArea { anchors.fill: parent; visible: menu.visible; onClicked: menu.close() }
    ActionsMenu {
        id: menu
        visible: actions.length > 0
        maxHeight: panel.height - 16
        function close() { actions = []; }
        onPicked: i => panel.runMenu(i)
    }
}
