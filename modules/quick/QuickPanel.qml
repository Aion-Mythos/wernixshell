// Quick itself, drawn as a "dynamic island": a compact pill at the top that grows into a results panel as you type and
// shrinks back when you clear the text or close it. Search field, source filters, grouped results, a preview pane when
// the panel is wide, an action menu and a footer of key hints.
//
// Keys: Up/Down move, Enter runs the default action, Ctrl+Enter and Alt+Enter the second and third, Right (at the end of
// the text) or a right click opens the action menu, Tab / Shift+Tab change the filter, Esc steps back and then closes.
import QtQuick
import qs.components
import qs.config
import qs.services
import "../../utils/Rows.js" as Rows
import "../../utils/QuickSources.js" as Sources

Item {
    id: island
    property real screenWidth: 1920
    property bool shown: QuickState.open       // the window animates the collapse itself; this is "should look open"

    // ---- what is shown -------------------------------------------------------------------------------------------
    readonly property string query: field.text
    readonly property string filter: QuickState.filter
    readonly property var found: QuickSearch.find(query, filter)
    readonly property var layout: Rows.build(found.sections, 1)
    readonly property var items: layout.items
    property string currentKey: ""             // the selected result, by key, so a late file answer does not move it
    property int current: 0
    readonly property var item: items[current] ?? null
    readonly property bool expanded: shown && (query.trim() !== "" || items.length > 0 || QuickState.openWith !== null)
    readonly property var filterList: [{ id: "all", name: "All" }, ...Settings.quick.sources.filter(id => Sources.byId(id)?.filter).map(id => ({ id, name: Sources.byId(id).name.replace("Files and folders", "Files").replace("Clipboard history", "Clipboard").replace("Open windows", "Windows") }))]
    readonly property string filterName: filter === "all" ? "" : filterList.find(f => f.id === filter)?.name ?? ""
    readonly property bool wide: Settings.quick.preview && screenWidth >= 1280
    property string armedKey: ""               // a risky command that has had its first Enter
    property int menuFor: -1                   // flat index of the result whose action menu is open
    property real menuX: 0
    property real menuY: 0

    // ---- size: a pill, or the full panel ---------------------------------------------------------------------------
    readonly property real pillWidth: 520
    readonly property real fullWidth: Math.min(screenWidth - 48, wide ? 1040 : 720)
    readonly property real bodyHeight: Math.max(wide ? 300 : 120, Math.min(list.contentHeight + 8, 470))
    readonly property real fullHeight: field.height + 1 + filters.height + bodyHeight + footer.height
    width: expanded ? fullWidth : pillWidth
    height: expanded ? fullHeight : field.height
    Behavior on width { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutQuint } }
    Behavior on height { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutQuint } }

    // ---- the island ------------------------------------------------------------------------------------------------
    // A soft shadow under the shape (the shape itself is drawn below, opaque enough to read on any wallpaper).
    Rectangle {
        anchors.fill: shape; anchors.margins: -1
        radius: shape.radius + 1
        color: "transparent"
        border { width: 1; color: Qt.alpha(Theme.c("shadow"), 0.35) }
        opacity: 0.5
    }
    Rectangle {
        id: shape
        anchors.fill: parent
        radius: Theme.radius(28)
        color: Qt.alpha(Theme.themeMode === "light" ? Theme.surfaceLowest : Theme.surface, 0.96 * Theme.opacity)
        border { width: 1; color: Qt.alpha(Theme.text, Theme.themeMode === "light" ? 0.14 : 0.12) }
    }
    MouseArea { anchors.fill: parent; onClicked: island.menuFor = -1 }       // clicks inside never reach the window behind

    // ---- parts -----------------------------------------------------------------------------------------------------
    QuickField {
        id: field
        width: parent.width
        filterName: island.expanded ? "" : island.filterName
        placeholder: QuickState.openWith ? "Open " + QuickState.openWith.title + " with…" : "Search apps, files, settings…"
        onKeyPressed: e => island.handleKey(e)
        onTextChanged: { island.currentKey = ""; island.armedKey = ""; island.menuFor = -1; QuickSearch.prepare(text, island.filter); }
    }

    // Everything below the field fades in as the island grows and out as it shrinks.
    Item {
        id: body
        y: field.height
        width: parent.width; height: parent.height - field.height
        opacity: island.expanded ? 1 : 0
        clip: true
        Behavior on opacity { NumberAnimation { duration: Theme.dur(island.expanded ? 220 : 90) } }

        Rectangle { width: parent.width; height: 1; color: Theme.outline }
        QuickFilters {
            id: filters
            y: 1; width: parent.width
            filters: island.filterList
            current: island.filter
            onPicked: id => { QuickState.filter = id; field.focusInput(); }
        }
        Item {
            id: main
            y: 1 + filters.height; width: parent.width; height: island.bodyHeight
            QuickList {
                id: list
                x: 8; width: (island.wide ? parent.width - previewWidth : parent.width) - 16 - (island.wide ? 0 : 0); height: parent.height
                readonly property real previewWidth: 360
                rows: island.layout.rows
                current: island.current
                armedKey: island.armedKey
                onHovered: (i, sx, sy) => island.hoverAt(i, sx, sy)
                onActivated: i => { island.select(i); island.run(""); }
                onContextRequested: (i, x, y) => { island.select(i); const p = island.mapFromItem(null, x, y); island.openMenu(p.x, p.y); }
            }
            Label {      // nothing found
                visible: island.items.length === 0 && island.query.trim() !== ""
                x: 8; width: list.width; y: 28; horizontalAlignment: Text.AlignHCenter
                text: "No results"; color: Theme.textDim; font.pixelSize: 14
            }
            Rectangle { visible: island.wide; x: main.width - list.previewWidth; width: 1; height: parent.height - 8; y: 0; color: Theme.outline }
            QuickPreview {
                visible: island.wide
                x: main.width - list.previewWidth + 1; width: list.previewWidth - 1; height: parent.height
                item: island.item
            }
        }
        QuickFooter {
            id: footer
            y: parent.height - height; width: parent.width
            item: island.item
            status: Wernixd.status
            tookUs: Wernixd.tookUs
            showTiming: Settings.quick.timing
        }
    }

    QuickMenu {
        id: menu
        visible: island.menuFor >= 0 && island.items[island.menuFor] !== undefined
        z: 10
        x: island.menuX; y: island.menuY
        actions: island.items[island.menuFor]?.actions ?? []
        onPicked: id => island.runMenu(id)
    }

    // ---- behaviour -------------------------------------------------------------------------------------------------
    function select(i) {
        if (i === current) return;
        current = i; armedKey = "";
        currentKey = items[i]?.key ?? "";
    }
    // The pointer picks a row only when it really moves: a list that slides or grows under a still pointer must not steal the selection.
    property real pointerX: -1
    property real pointerY: -1
    function hoverAt(i, sx, sy) {
        const first = pointerX < 0, moved = Math.abs(sx - pointerX) + Math.abs(sy - pointerY) > 3;
        pointerX = sx; pointerY = sy;
        if (moved && !first) select(i);
    }
    // When the results change (a late answer from wernixd, a favourite toggled), keep the same result selected if it is still there.
    onLayoutChanged: {
        const at = currentKey === "" ? -1 : layout.items.findIndex(x => x.key === currentKey);
        current = at >= 0 ? at : Math.max(0, layout.items.findIndex(x => !x.hint));
        if (at < 0) { currentKey = ""; armedKey = ""; }
        if (menuFor >= layout.items.length) menuFor = -1;
    }
    onCurrentChanged: {
        const r = Rows.rowOf(layout.rows, current);
        if (r >= 0) list.scrollToRow(layout.rows[r - 1]?.type === "header" ? r - 1 : r);
    }

    function reset() {
        field.clear();
        QuickState.filter = "all"; QuickState.openWith = null;
        current = 0; currentKey = ""; armedKey = ""; menuFor = -1; pointerX = -1; pointerY = -1;
        field.focusInput();
        if (QuickState.handedQuery !== "") { field.text = QuickState.handedQuery; QuickState.handedQuery = ""; }
    }
    Connections {
        target: QuickState
        function onQueryHanded(text) { field.text = text; QuickState.handedQuery = ""; }
        function onFilterChanged() { QuickSearch.prepare(field.text, QuickState.filter); island.current = 0; island.currentKey = ""; }
        function onOpenWithChanged() { field.clear(); island.current = 0; }
    }

    function openMenu(x, y) {
        if (!item || (item.actions?.length ?? 0) < 2) return;
        menuFor = current;
        menu.hot = 0;
        menuX = Math.max(8, Math.min(x, width - menu.width - 8));
        menuY = Math.max(field.height, Math.min(y, height - menu.height - 8));
    }
    function run(actionId) {
        const it = item;
        if (!it) return;
        const id = actionId || it.actions?.[0]?.id;
        if (it.risky && id === "run" && armedKey !== it.key) { armedKey = it.key; return; }
        if (QuickSearch.perform(it, id)) QuickState.open = false;
    }
    function runMenu(id) {
        menuFor = -1;
        run(id);
    }
    function cycleFilter(step) {
        const ids = filterList.map(f => f.id);
        QuickState.filter = ids[(ids.indexOf(filter) + step + ids.length) % ids.length];
    }

    function handleKey(e) {
        const ctrl = e.modifiers & Qt.ControlModifier, alt = e.modifiers & Qt.AltModifier;
        e.accepted = true;
        if (menuFor >= 0) {                                    // the action menu has the keys while it is open
            const n = menu.actions.length;
            if (e.key === Qt.Key_Down) menu.hot = Math.min(n - 1, menu.hot + 1);
            else if (e.key === Qt.Key_Up) menu.hot = Math.max(0, menu.hot - 1);
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) island.runMenu(menu.actions[menu.hot].id);
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Escape) menuFor = -1;
            return;
        }
        if (e.key === Qt.Key_Down) select(Rows.vertical(layout.rows, current, 1));
        else if (e.key === Qt.Key_Up) select(Rows.vertical(layout.rows, current, -1));
        else if (e.key === Qt.Key_PageDown) select(Math.min(items.length - 1, current + 6));
        else if (e.key === Qt.Key_PageUp) select(Math.max(0, current - 6));
        else if (e.key === Qt.Key_Tab) cycleFilter(1);
        else if (e.key === Qt.Key_Backtab) cycleFilter(-1);
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
            if (ctrl) run(item?.actions?.[1]?.id ?? "");
            else if (alt) run(item?.actions?.[2]?.id ?? "");
            else run("");
        }
        else if (e.key === Qt.Key_Right && field.cursorPosition >= field.text.length && item && (item.actions?.length ?? 0) > 1) {
            const row = list.itemAtIndex(Rows.rowOf(layout.rows, current));
            const at = row ? row.mapToItem(island, 0, 0) : { x: 0, y: field.height + 60 };
            openMenu(list.x + list.width - menu.width - 16, at.y + 40);
        }
        else if (e.key === Qt.Key_Escape) {
            if (QuickState.openWith) QuickState.openWith = null;
            else if (field.text !== "") field.clear();
            else if (QuickState.filter !== "all") QuickState.filter = "all";
            else QuickState.open = false;
        }
        else e.accepted = false;                               // everything else is typing
    }
}
