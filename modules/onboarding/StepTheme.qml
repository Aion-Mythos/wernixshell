// Wizard step 2: pick a colour theme (every variant of every theme, one tile each).
import QtQuick
import qs.components
import qs.config
import qs.services

Flickable {
    id: step
    contentHeight: grid.height + 8
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    readonly property var options: Themes.all.reduce((acc, t) => acc.concat(t.flavours.map(f => ({ theme: t.id, flavour: f.id, label: t.label + (t.flavours.length > 1 ? "  ·  " + f.label : ""), swatch: f.swatch }))), [])

    Flow {
        id: grid
        width: parent.width; spacing: 12
        Repeater {
            model: step.options
            Choice {
                id: tile
                required property var modelData
                width: (grid.width - 24) / 3; height: 96
                selected: Settings.theme.name === modelData.theme && Settings.theme.flavour === modelData.flavour
                onClicked: Themes.apply(modelData.theme, modelData.flavour)
                Rectangle { x: 10; y: 10; width: parent.width - 20; height: 48; radius: Theme.radius(10); color: "#" + tile.modelData.swatch[0]
                    Row { anchors { left: parent.left; bottom: parent.bottom; margins: 8 } spacing: 4
                          Repeater { model: [2, 3, 4]; Rectangle { required property int modelData; width: 22; height: 8; radius: 4; color: "#" + tile.modelData.swatch[modelData] } } } }
                Label { x: 12; y: 66; width: parent.width - 24; elide: Text.ElideRight; text: tile.modelData.label; font.pixelSize: 13 }
            }
        }
    }
}
