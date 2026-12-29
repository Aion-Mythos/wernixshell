// Quick itself: a tongue with cut corners that hangs from the top middle of the screen. Summoned it is only a small search
// field; as soon as there is text it grows wider and the results show below it, and clearing the text takes them back.
//
// Keys: Up/Down move through the results, Enter runs the default action, Tab / Shift+Tab move through the small action
// buttons of the selected row (Enter then runs the focused one), Esc steps back and then closes.
// A session action has to be held, with Enter or the pointer.
// Prefixes narrow it to one source: > command, ? web, : emoji. The calculator needs no prefix.
import QtQuick
import qs.components
import qs.config
import qs.services
import "../../utils/QuickMatch.js" as Match

Item {
    id: tongue
    property real maxWidth: 680
    property real maxHeight: 700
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
    property string keyHeld: ""                // the session action Enter is held on
    onShownChanged: keyHeld = ""
    readonly property bool expanded: shown && (query.trim() !== "" || QuickState.openWith !== null)
    readonly property string modeName: found.mode === "commands" ? "Command" : found.mode === "web" ? "Web" : found.mode === "emoji" ? "Emoji" : found.mode === "openwith" ? "Open with" : ""
    readonly property bool hasFiles: items.some(i => i.source === "files" && !i.hint)
    readonly property string timing: Settings.quick.timing && hasFiles && Wernixd.tookUs >= 0
        ? Match.took(Wernixd.tookUs) + (Wernixd.status ? " · " + Wernixd.status.files.toLocaleString(Qt.locale(), "f", 0) + " files" : "") : ""

    // ---- size ------------------------------------------------------------------------------------------------------
    readonly property int rowHeight: 54
    readonly property int pad: 12
    // As many whole rows as fit under the search text, eight at most.
    readonly property int rows: Math.max(3, Math.min(8, Math.floor((maxHeight - field.height - pad * 2) / rowHeight)))
    readonly property real listHeight: items.length === 0 ? rowHeight : Math.min(rows, items.length) * rowHeight
    height: field.height + (expanded ? listHeight + pad * 2 : 0)
    width: Math.min(expanded ? 680 : 380, maxWidth)
    Behavior on width { NumberAnimation { duration: Theme.dur(240); easing.type: Theme.ease } }
    Behavior on height { NumberAnimation { duration: Theme.dur(240); easing.type: Theme.ease } }

    CutShape {
        anchors.fill: parent; fill: Theme.panel
        bottomLeft: 24; bottomRight: 24
    }
    MouseArea { anchors.fill: parent }          // clicks inside never reach the window behind

    // ---- parts -----------------------------------------------------------------------------------------------------
    QuickField {
        id: field
        x: 24; width: parent.width - 48
        lined: tongue.expanded
        mode: tongue.expanded ? tongue.modeName : ""
        hint: tongue.expanded ? tongue.timing : ""
        placeholder: QuickState.openWith ? "Open " + QuickState.openWith.title + " with…" : "Search"
        onKeyPressed: e => tongue.handleKey(e)
        onKeyReleased: e => { if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !e.isAutoRepeat) tongue.keyHeld = ""; }
        onTypingChanged: tongue.keyHeld = ""
        onTextChanged: { tongue.keyHeld = ""; tongue.currentKey = ""; tongue.armedKey = ""; tongue.actionFocus = -1; QuickSearch.prepare(text); }
    }

    // The results fade in as the tongue grows and out as it shrinks.
    Item {
        y: field.height
        width: parent.width; height: Math.max(0, parent.height - field.height)
        opacity: tongue.expanded ? 1 : 0
        clip: true
        Behavior on opacity { NumberAnimation { duration: Theme.dur(tongue.expanded ? 200 : 80); easing.type: Theme.ease } }

        QuickList {
            id: list
            x: tongue.pad; y: tongue.pad
            width: parent.width - tongue.pad * 2; height: tongue.listHeight
            visible: tongue.items.length > 0
            items: tongue.items
            current: tongue.current
            actionFocus: tongue.actionFocus
            armedKey: tongue.armedKey
            keyHeld: tongue.shown ? tongue.keyHeld : ""
            onConfirmed: i => { if (QuickSearch.perform(tongue.items[i], "run")) QuickState.open = false; }
            onHovered: (i, sx, sy) => tongue.hoverAt(i, sx, sy)
            onActivated: i => { tongue.select(i); tongue.run(""); }
            onActionTriggered: (i, id) => { tongue.select(i); tongue.run(id); }
        }
        Label {
            visible: tongue.items.length === 0
            x: 24; y: tongue.pad; height: tongue.rowHeight
            text: "No results"; color: Theme.textDim; font.pixelSize: 15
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
    onCurrentChanged: { keyHeld = ""; if (current >= 0 && current < items.length) list.scrollTo(current); }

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
            if (QuickState.openWith) { tongue.savedQuery = field.text; field.clear(); }
            else { const back = tongue.savedQuery; tongue.savedQuery = ""; field.text = back; }
            tongue.current = 0; tongue.currentKey = ""; tongue.actionFocus = -1;
            QuickSearch.prepare(field.text);
        }
    }

    function run(actionId) {
        const it = item;
        if (!it || it.action) return;                          // session actions only run when held (QuickRow)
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
        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && item?.action) { if (!e.isAutoRepeat) keyHeld = item.key; }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) run(actionFocus >= 0 ? item?.actions?.[actionFocus]?.id ?? "" : "");
        else if (e.key === Qt.Key_Escape) {
            if (actionFocus >= 0) actionFocus = -1;
            else if (QuickState.openWith) QuickState.openWith = null;
            else QuickState.open = false;
        }
        else e.accepted = false;                               // everything else is typing
    }
}
