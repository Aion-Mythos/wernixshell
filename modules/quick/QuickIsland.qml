// Quick itself. Summoned, it is a small dynamic-island pill at the top edge of the screen: only a search field. As soon as
// there is text it morphs (it widens, then drops down, the corner radius easing) into a slim KRunner-style bar: the search
// line and one list of results. Clearing the text shrinks it back to the pill; Esc morphs it closed.
//
// Keys: Up/Down move through the results, Enter runs the default action, Tab / Shift+Tab move through the small action
// buttons of the selected row (Enter then runs the focused one), Esc steps back and then closes.
// Prefixes narrow it to one source: > command, ? web, : emoji. The calculator needs no prefix.
import QtQuick
import qs.components
import qs.config
import qs.services
import "../../utils/QuickMatch.js" as Match

Item {
    id: island
    property real screenWidth: 1920
    readonly property bool shown: QuickState.open

    // ---- what is shown -------------------------------------------------------------------------------------------
    readonly property string query: field.text
    readonly property var found: QuickSearch.find(query)
    readonly property var items: found.items
    property int current: 0                    // the selected result; the top one is preselected
    property string currentKey: ""             // set once you move it yourself, so a late file answer does not take it away
    property int actionFocus: -1               // Tab focus on the selected row's action buttons
    property string armedKey: ""               // a risky command that has had its first Enter
    readonly property var item: items[current] ?? null
    readonly property bool expanded: shown && (query.trim() !== "" || QuickState.openWith !== null)
    readonly property string modeName: found.mode === "commands" ? "Command" : found.mode === "web" ? "Web" : found.mode === "emoji" ? "Emoji" : found.mode === "openwith" ? "Open with" : ""
    readonly property bool hasFiles: items.some(i => i.source === "files" && !i.hint)
    readonly property string timing: Settings.quick.timing && hasFiles && Wernixd.tookUs >= 0
        ? Match.took(Wernixd.tookUs) + (Wernixd.status ? " · " + Wernixd.status.files.toLocaleString(Qt.locale(), "f", 0) + " files" : "") : ""

    // ---- size: the pill, or the bar -------------------------------------------------------------------------------
    readonly property real pillWidth: 300
    readonly property real pillHeight: field.height
    readonly property real barWidth: Math.max(pillWidth, Math.min(screenWidth - 48, 660))
    readonly property int rowHeight: 42
    readonly property int listPad: 6
    readonly property real listHeight: items.length === 0 ? 40 : Math.min(8, items.length) * rowHeight
    readonly property real barHeight: pillHeight + 1 + listPad * 2 + listHeight
    property real curWidth: pillWidth
    property real curHeight: pillHeight
    width: curWidth
    height: curHeight

    // The motion: opening widens first and drops down a beat later; closing pulls the height in first. Height changes from
    // a growing or shrinking list follow on their own. With animations off (Theme.dur is 0) everything is instant.
    readonly property bool settled: !grow.running && !shrink.running
    ParallelAnimation {
        id: grow
        NumberAnimation { target: island; property: "curWidth"; to: island.barWidth; duration: Theme.dur(240); easing.type: Easing.OutCubic }
        SequentialAnimation {
            PauseAnimation { duration: Theme.dur(100) }
            NumberAnimation { target: island; property: "curHeight"; to: island.barHeight; duration: Theme.dur(300); easing.type: Easing.OutQuint }
        }
        onRunningChanged: if (!running && island.expanded && island.curHeight !== island.barHeight) follow.restart()
    }
    ParallelAnimation {
        id: shrink
        NumberAnimation { target: island; property: "curHeight"; to: island.pillHeight; duration: Theme.dur(220); easing.type: Easing.OutCubic }
        SequentialAnimation {
            PauseAnimation { duration: Theme.dur(110) }
            NumberAnimation { target: island; property: "curWidth"; to: island.pillWidth; duration: Theme.dur(240); easing.type: Easing.OutCubic }
        }
    }
    NumberAnimation { id: follow; target: island; property: "curHeight"; to: island.barHeight; duration: Theme.dur(170); easing.type: Easing.OutCubic }
    onExpandedChanged: {
        follow.stop();
        if (expanded) { shrink.stop(); grow.restart(); }
        else { grow.stop(); shrink.restart(); }
    }
    // (Later, so the animations' own `to` bindings have caught up with the new size. The window is 0 wide on the very first open.)
    onBarHeightChanged: Qt.callLater(() => { if (expanded && settled) follow.restart(); })
    onBarWidthChanged: Qt.callLater(() => { if (!expanded) return; if (settled) curWidth = barWidth; else if (grow.running) grow.restart(); })

    // ---- the shape: flat against the screen edge, rounded below ---------------------------------------------------
    readonly property real corner: 25 - 5 * Math.max(0, Math.min(1, (curHeight - pillHeight) / 60))
    Item {
        anchors.fill: parent
        clip: true
        Rectangle {
            y: -island.corner
            width: parent.width; height: parent.height + island.corner
            radius: island.corner
            color: Theme.surfaceLowest
            border { width: 1; color: Qt.alpha(Theme.text, Theme.themeMode === "light" ? 0.16 : 0.10) }
        }
    }
    MouseArea { anchors.fill: parent }          // clicks inside never reach the window behind

    // ---- parts -----------------------------------------------------------------------------------------------------
    QuickField {
        id: field
        width: parent.width
        mode: island.expanded ? island.modeName : ""
        hint: island.expanded ? island.timing : ""
        placeholder: QuickState.openWith ? "Open " + QuickState.openWith.title + " with…" : "Search"
        onKeyPressed: e => island.handleKey(e)
        onTextChanged: { island.currentKey = ""; island.armedKey = ""; island.actionFocus = -1; QuickSearch.prepare(text); }
    }

    // The results fade in as the bar drops down and out as it shrinks.
    Item {
        y: field.height
        width: parent.width; height: Math.max(0, parent.height - field.height)
        opacity: island.expanded ? 1 : 0
        clip: true
        Behavior on opacity { NumberAnimation { duration: Theme.dur(island.expanded ? 200 : 80) } }

        Rectangle { width: parent.width; height: 1; color: Theme.outline }
        QuickList {
            id: list
            x: island.listPad; y: 1 + island.listPad
            width: parent.width - island.listPad * 2; height: island.listHeight
            visible: island.items.length > 0
            items: island.items
            current: island.current
            actionFocus: island.actionFocus
            armedKey: island.armedKey
            onHovered: (i, sx, sy) => island.hoverAt(i, sx, sy)
            onActivated: i => { island.select(i); island.run(""); }
            onActionTriggered: (i, id) => { island.select(i); island.run(id); }
        }
        Label {
            visible: island.items.length === 0
            x: 0; y: 1 + island.listPad; width: parent.width; height: island.listHeight
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            text: "No results"; color: Theme.textDim; font.pixelSize: 13
        }
    }

    // ---- behaviour -------------------------------------------------------------------------------------------------
    function select(i) {
        const at = Math.max(0, Math.min(items.length - 1, i));
        actionFocus = -1;
        if (at === current) return;
        current = at; armedKey = "";
        currentKey = items[at]?.key ?? "";
    }
    // The pointer picks a row only when it really moves: a list that slides or grows under a still pointer must not steal the selection.
    property real pointerX: -1
    property real pointerY: -1
    function hoverAt(i, sx, sy) {
        const first = pointerX < 0, moved = Math.abs(sx - pointerX) + Math.abs(sy - pointerY) > 3;
        pointerX = sx; pointerY = sy;
        if (moved && !first) select(i);
    }
    // When the results change (a late answer from wernixd), keep the same result selected if you moved it; otherwise the best one stays on top.
    onItemsChanged: {
        const at = currentKey === "" ? -1 : items.findIndex(x => x.key === currentKey);
        if (at < 0) { currentKey = ""; armedKey = ""; actionFocus = -1; }
        current = Math.max(0, at);
        if (at < 0 && !list.moving) list.toTop();
    }
    onCurrentChanged: if (current >= 0 && current < items.length) list.scrollTo(current)

    property string savedQuery: ""
    function reset() {
        savedQuery = "";
        field.clear();
        QuickState.openWith = null;
        current = 0; currentKey = ""; armedKey = ""; actionFocus = -1; pointerX = -1; pointerY = -1;
        field.focusInput();
        if (QuickState.handedQuery !== "") field.text = QuickState.handedQuery;      // QuickState forgets it when Quick closes
    }
    Connections {
        target: QuickState
        function onQueryHanded(text) { field.text = text; }
        function onOpenWithChanged() {                          // the app picker takes the search line; leaving it brings your text back
            if (QuickState.openWith) { island.savedQuery = field.text; field.clear(); }
            else { const back = island.savedQuery; island.savedQuery = ""; field.text = back; }
            island.current = 0; island.currentKey = ""; island.actionFocus = -1;
            QuickSearch.prepare(field.text);
        }
    }

    function run(actionId) {
        const it = item;
        if (!it) return;
        const id = actionId || it.primary;
        if (it.risky && id === "run" && armedKey !== it.key) { armedKey = it.key; return; }
        if (QuickSearch.perform(it, id)) QuickState.open = false;
    }
    // Tab: through the action buttons of the selected row and back to "none" (Enter then runs the default action).
    function cycleAction(step) {
        const n = item?.actions?.length ?? 0;
        if (n === 0) return;
        currentKey = item.key;                                 // once you are on its buttons, a late answer must not swap the row
        const next = actionFocus + step;
        actionFocus = next >= n ? -1 : next < -1 ? n - 1 : next;
    }

    function handleKey(e) {
        e.accepted = true;
        if (e.key === Qt.Key_Down) select(current + 1);
        else if (e.key === Qt.Key_Up) select(current - 1);
        else if (e.key === Qt.Key_PageDown) select(current + 6);
        else if (e.key === Qt.Key_PageUp) select(current - 6);
        else if (e.key === Qt.Key_Tab) cycleAction(1);
        else if (e.key === Qt.Key_Backtab) cycleAction(-1);
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) run(actionFocus >= 0 ? item?.actions?.[actionFocus]?.id ?? "" : "");
        else if (e.key === Qt.Key_Escape) {
            if (actionFocus >= 0) actionFocus = -1;
            else if (QuickState.openWith) QuickState.openWith = null;
            else QuickState.open = false;
        }
        else e.accepted = false;                               // everything else is typing
    }
}
