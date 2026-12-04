// One settings tile. Tiles that sit together form a connected block: the first has big top corners, the last big
// bottom corners, the ones between only slightly rounded (RowGroup sets `first` and `last` for you).
// With `interactive: true` it reacts to hover and press and emits `clicked`. A `settingId` makes it findable from search.
import QtQuick
import qs.config
import qs.services

Rectangle {
    id: tile
    property bool first: false
    property bool last: false
    property bool interactive: false
    property bool grouped: false           // set by RowGroup: the group draws one outline and hairlines, the row only its fill
    property string settingId: ""
    property string settingPath: ""         // "group.key" of the setting this row edits: makes it resettable and nameable in the undo toast
    signal clicked()

    readonly property string pathGroup: settingPath.split(".")[0]
    readonly property string pathKey: settingPath.split(".")[1] ?? ""
    readonly property bool canReset: settingPath !== "" && !Settings.isDefault(pathGroup, pathKey)
    function resetSetting() { Settings.reset(pathGroup, pathKey); }
    readonly property bool flashing: settingId !== "" && SettingsState.highlight === settingId
    readonly property int big: Theme.radius(16)       // follows Style > Corner rounding
    readonly property int small: grouped ? 0 : Theme.radius(4)

    color: Qt.alpha(Theme.surface, Theme.opacity)         // see-through along with the window (Style > Panel transparency)
    border { width: grouped ? 0 : Math.max(1, Theme.borderWidth); color: Qt.alpha(Theme.text, 0.10) }      // the glass rim, like the dashboard tiles (a group draws its own)
    topLeftRadius: first ? big : small
    topRightRadius: first ? big : small
    bottomLeftRadius: last ? big : small
    bottomRightRadius: last ? big : small
    Behavior on topLeftRadius { NumberAnimation { duration: Theme.dur(120) } }
    Behavior on topRightRadius { NumberAnimation { duration: Theme.dur(120) } }
    Behavior on bottomLeftRadius { NumberAnimation { duration: Theme.dur(120) } }
    Behavior on bottomRightRadius { NumberAnimation { duration: Theme.dur(120) } }

    // Search results scroll to tiles by id, so tiles register themselves (see SettingsState.rows).
    Component.onCompleted: {
        if (settingId !== "") SettingsState.rows[settingId] = tile;
        if (settingPath !== "") SettingsState.labels[settingPath] = tile["label"] ?? tile["text"] ?? "";
    }
    Component.onDestruction: if (settingId !== "" && SettingsState.rows[settingId] === tile) delete SettingsState.rows[settingId]

    Rectangle {      // the sheen: light at the top, fading out
        anchors { fill: parent; margins: 1 }
        topLeftRadius: Math.max(0, tile.topLeftRadius - 1); topRightRadius: Math.max(0, tile.topRightRadius - 1)
        bottomLeftRadius: Math.max(0, tile.bottomLeftRadius - 1); bottomRightRadius: Math.max(0, tile.bottomRightRadius - 1)
        gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(Theme.text, 0.05) } GradientStop { position: 0.7; color: "transparent" } }
    }

    // Hover, press and "you found it" wash, drawn over the tile with the same corners.
    Rectangle {
        anchors.fill: parent
        topLeftRadius: tile.topLeftRadius; topRightRadius: tile.topRightRadius
        bottomLeftRadius: tile.bottomLeftRadius; bottomRightRadius: tile.bottomRightRadius
        color: tile.flashing ? Qt.alpha(Theme.accent, 0.22)
             : tile.interactive && tap.pressed ? Qt.alpha(Theme.text, 0.14)
             : tile.interactive && hover.hovered ? Qt.alpha(Theme.text, 0.07) : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
    }
    HoverHandler { id: hover; enabled: tile.interactive }
    TapHandler { id: tap; enabled: tile.interactive; onTapped: tile.clicked() }
}
