// One settings row. Rows that sit together in a RowGroup form a boxed list: the group draws the card, the rows draw
// only a hairline under themselves and a soft wash on hover. RowGroup sets `first` and `last` so the wash follows the
// card's rounded corners. With `interactive: true` the whole row reacts to the pointer and to Tab, Enter and Space and
// emits `clicked`. A `settingId` makes it findable from search; a `settingPath` makes it resettable.
import QtQuick
import qs.config
import qs.services

Rectangle {
    id: tile
    property bool first: false
    property bool last: false
    property bool interactive: false
    property bool grouped: false           // set by RowGroup: the group draws the card, the row only its wash and hairline
    property string settingId: ""
    property string settingPath: ""         // "group.key" of the setting this row edits: makes it resettable and nameable in the undo toast
    signal clicked()

    readonly property string pathGroup: settingPath.split(".")[0]
    readonly property string pathKey: settingPath.split(".")[1] ?? ""
    readonly property bool canReset: settingPath !== "" && !Settings.isDefault(pathGroup, pathKey)
    function resetSetting() { Settings.reset(pathGroup, pathKey); }
    readonly property bool flashing: settingId !== "" && SettingsState.highlight === settingId
    readonly property bool hovered: hover.hovered
    readonly property int big: Theme.radius(12)      // follows Style > Corner rounding

    color: grouped ? "transparent" : SettingsState.cardFill
    border { width: grouped ? 0 : 1; color: Theme.outline }
    topLeftRadius: first ? big : 0
    topRightRadius: first ? big : 0
    bottomLeftRadius: last ? big : 0
    bottomRightRadius: last ? big : 0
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

    // Hover, press and "you found it" wash, drawn over the row with the same corners.
    Rectangle {
        anchors.fill: parent
        topLeftRadius: tile.topLeftRadius; topRightRadius: tile.topRightRadius
        bottomLeftRadius: tile.bottomLeftRadius; bottomRightRadius: tile.bottomRightRadius
        color: tile.flashing ? Qt.alpha(Theme.accent, 0.18)
             : tile.interactive && tap.pressed ? Qt.alpha(Theme.text, 0.10)
             : tile.interactive && hover.hovered ? Qt.alpha(Theme.text, 0.05) : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
    }
    Rectangle {      // the hairline between rows
        visible: tile.grouped && !tile.last
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1; color: Theme.outline
    }
    FocusRing { active: tile.interactive && tile.activeFocus; inset: 2 }
    HoverHandler { id: hover }
    TapHandler { id: tap; enabled: tile.interactive; onTapped: tile.clicked() }
}
