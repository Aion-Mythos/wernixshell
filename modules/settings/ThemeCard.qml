// One theme in the grid: a big preview tile in the theme's own colours with a strip of accent pills, the name, and a
// chip per variant (Mocha, Latte, ...). Clicking the tile applies the shown variant; clicking a chip applies that one.
import QtQuick
import qs.components
import qs.config
import qs.services

Item {
    id: card
    required property var theme                        // one entry of Themes.catalogue
    readonly property bool active: Settings.theme.name === theme.id
    property string hoverId: ""                        // variant under the mouse, previewed while hovering
    readonly property string shown: hoverId !== "" ? hoverId : active ? Settings.theme.flavour : theme.flavours[0].id
    readonly property var flavour: theme.flavours.find(f => f.id === shown) ?? theme.flavours[0]
    // The dark tile shows the Tinted colours while Tinted is on.
    readonly property var swatch: Settings.theme.themeVariant === "tinted" && flavour.swatchTinted ? flavour.swatchTinted : flavour.swatch

    height: tile.height + 8 + name.height + (theme.flavours.length > 1 ? chips.height + 6 : 0)

    Rectangle {
        id: tile
        width: parent.width; height: Math.round(width * 0.6)
        radius: Theme.radius(16)
        color: "#" + card.swatch[0]            // the theme's own background colour
        Behavior on color { ColorAnimation { duration: Theme.dur(150) } }

        // The accent strip along the bottom: primary, secondary, tertiary and a surface tone.
        Row {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
            spacing: 4
            Repeater {
                model: [2, 3, 4, 1]
                Rectangle {
                    required property int modelData
                    width: (tile.width - 20 - 12) / 4; height: 14; radius: Theme.radius(7)
                    color: "#" + card.swatch[modelData]
                    Behavior on color { ColorAnimation { duration: Theme.dur(150) } }
                }
            }
        }
        Rectangle {   // hover wash
            anchors.fill: parent; radius: parent.radius
            color: Qt.alpha(Theme.text, hover.hovered ? 0.06 : 0)
            Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
        }
        Rectangle {   // outline for the applied theme
            anchors.fill: parent; radius: parent.radius; color: "transparent"
            border { width: 2; color: card.active ? Theme.accent : "transparent" }
            Behavior on border.color { ColorAnimation { duration: Theme.dur(150) } }
        }
        // Small buttons in the corner while the mouse is over the card: favourite, hide, copy, and (your own themes) edit and delete.
        Row {
            anchors { top: parent.top; right: parent.right; margins: 8 }
            spacing: 4
            opacity: hover.hovered || actionHover.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(120) } }
            HoverHandler { id: actionHover }
            Repeater {
                model: [
                    { icon: Themes.isFavourite(card.theme.id) ? "star" : "star_border", tip: "favourite", run: () => Themes.toggleFavourite(card.theme.id) },
                    { icon: Themes.isHidden(card.theme.id) ? "visibility" : "visibility_off", tip: "hide", run: () => Themes.toggleHidden(card.theme.id) },
                    { icon: "content_copy", tip: "duplicate", run: () => Themes.duplicate(card.theme.id, card.flavour.id) },
                    { icon: "edit", tip: "edit", custom: true, run: () => { Themes.apply(card.theme.id, "custom"); SettingsState.pushPage("pages/ThemeEditor.qml"); } },
                    { icon: "delete", tip: "delete", custom: true, run: () => Themes.deleteCustom(card.theme.id) }
                ].filter(a => !a.custom || card.theme.custom)
                Rectangle {
                    required property var modelData
                    width: 26; height: 26; radius: Theme.radius(13)
                    color: Qt.alpha(Theme.background, 0.75)
                    Icon { anchors.centerIn: parent; text: modelData.icon; size: 16; color: Theme.text }
                    TapHandler { onTapped: modelData.run() }
                }
            }
        }
        HoverHandler { id: hover }
        TapHandler { onTapped: Themes.apply(card.theme.id, card.flavour.id) }
    }

    Label {
        id: name
        y: tile.height + 8
        width: parent.width; height: 20
        horizontalAlignment: Text.AlignHCenter
        text: card.theme.label
        color: card.active ? Theme.accent : Theme.textDim
        font.pixelSize: 13; font.weight: Font.Medium
        elide: Text.ElideRight
    }

    Flow {
        id: chips
        y: name.y + name.height + 6
        width: parent.width
        spacing: 4
        visible: card.theme.flavours.length > 1
        layoutDirection: Qt.LeftToRight
        Repeater {
            model: card.theme.flavours
            Rectangle {
                required property var modelData
                readonly property bool on: card.active && modelData.id === Settings.theme.flavour
                width: chipLabel.implicitWidth + 16; height: 24; radius: Theme.radius(12)
                color: on ? Theme.secondaryContainer : Theme.surfaceHigh
                Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
                Label { id: chipLabel; anchors.centerIn: parent; text: modelData.label; font.pixelSize: 11
                        color: parent.on ? Theme.textOnSecondaryContainer : Theme.textDim }
                HoverHandler { onHoveredChanged: card.hoverId = hovered ? modelData.id : "" }
                TapHandler { onTapped: Themes.apply(card.theme.id, modelData.id) }
            }
        }
    }
}
