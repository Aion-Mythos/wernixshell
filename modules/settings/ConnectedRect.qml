// One settings row: a flat full-width line. Rows that sit together in a RowGroup are separated by hairlines; with
// `interactive: true` the whole row reacts to the pointer and to Tab, Enter and Space and emits `clicked`.
// A `settingId` makes it findable from search; a `settingPath` makes it resettable.
import QtQuick
import qs.config
import qs.services

Rectangle {
    id: tile
    property bool first: false
    property bool last: false
    property bool interactive: false
    property bool grouped: false           // set by RowGroup: the row has no background of its own
    property string settingId: ""
    property string settingPath: ""         // "group.key" of the setting this row edits: makes it resettable and nameable in the undo toast
    signal clicked()

    readonly property string pathGroup: settingPath.split(".")[0]
    readonly property string pathKey: settingPath.split(".")[1] ?? ""
    readonly property bool canReset: settingPath !== "" && !Settings.isDefault(pathGroup, pathKey)
    function resetSetting() { Settings.reset(pathGroup, pathKey); }
    readonly property bool flashing: settingId !== "" && SettingsState.highlight === settingId
    readonly property bool hovered: hover.hovered

    color: grouped ? "transparent" : Theme.surface
    activeFocusOnTab: interactive
    Keys.onReturnPressed: if (interactive) clicked()
    Keys.onEnterPressed: if (interactive) clicked()
    Keys.onSpacePressed: if (interactive) clicked()

    // Search results scroll to rows by id, so rows register themselves (see SettingsState.rows).
    Component.onCompleted: {
        if (settingId !== "") SettingsState.rows[settingId] = tile;
        if (settingPath !== "") SettingsState.labels[settingPath] = tile["label"] ?? tile["text"] ?? "";
    }
    Component.onDestruction: if (settingId !== "" && SettingsState.rows[settingId] === tile) delete SettingsState.rows[settingId]

    // Hover, press and "you found it" wash.
    Rectangle {
        anchors.fill: parent
        color: tile.flashing ? Qt.alpha(Theme.accent, 0.22)
             : tile.interactive && tap.pressed ? Qt.alpha(Theme.text, 0.12)
             : tile.interactive && hover.hovered ? Qt.alpha(Theme.text, 0.07) : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
    }
    Rectangle { visible: tile.flashing; width: 4; height: parent.height; color: Theme.accent }
    Rectangle {      // the hairline between rows
        visible: tile.grouped && !tile.last
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 16 }
        height: 1; color: Theme.outline
    }
    FocusRing { active: tile.interactive && tile.activeFocus; inset: 0 }
    HoverHandler { id: hover }
    TapHandler { id: tap; enabled: tile.interactive; onTapped: tile.clicked() }
}
