// All apps, A to Z: category chips on top, a grid of hexagons or a list with a big letter at the start of each one, and
// a strip of letters at the right to jump with.
import QtQuick
import qs.components
import qs.services

Item {
    id: all
    property var apps: []
    property var categories: []
    property string category: "All"
    property bool grid: true
    property int current: 0
    signal categoryPicked(string category)
    signal activated(var item, bool fresh)
    signal hovered(int index)
    signal picked(int index)
    signal menuRequested(int index, real x, real y)

    readonly property int columns: grid ? 4 : 1
    readonly property var letters: [...new Set(apps.map(a => a.name.charAt(0).toUpperCase()))]
    onCurrentChanged: view.positionViewAtIndex(current, GridView.Contain)

    CategoryChips {
        id: chips
        width: parent.width
        categories: all.categories
        current: all.category
        onPicked: c => all.categoryPicked(c)
    }
    GridView {
        id: view
        y: chips.height + 12
        width: parent.width - 28
        height: all.height - y
        clip: true
        cellWidth: width / all.columns
        cellHeight: all.grid ? 124 : 56
        boundsBehavior: Flickable.StopAtBounds
        model: all.apps
        delegate: Loader {
            id: cell
            required property var modelData
            required property int index
            readonly property string letter: modelData.name.charAt(0).toUpperCase()
            width: view.cellWidth; height: view.cellHeight
            sourceComponent: all.grid ? tile : line
            Component {
                id: tile
                AppTile {
                    item: cell.modelData; showStar: true
                    selected: cell.index === all.current
                    onActivated: all.activated(item, false)
                    onHovered: all.hovered(cell.index)
                    onMenuRequested: (x, y) => all.menuRequested(cell.index, x, y)
                }
            }
            Component {
                id: line
                Item {
                    Label {
                        visible: cell.index === 0 || all.apps[cell.index - 1]?.name.charAt(0).toUpperCase() !== cell.letter
                        anchors.verticalCenter: parent.verticalCenter
                        text: cell.letter; font.family: Theme.fontTitle; font.pixelSize: 22; color: Theme.textDim
                    }
                    ResultItem {
                        x: 32; width: parent.width - 32; height: 54
                        item: cell.modelData
                        selected: cell.index === all.current
                        onActivated: all.activated(item, false)
                        onNewWindow: all.activated(item, true)
                        onHovered: all.hovered(cell.index)
                        onMenuRequested: (x, y) => all.menuRequested(cell.index, x, y)
                    }
                }
            }
        }
    }
    Column {
        anchors.right: parent.right
        y: view.y
        Repeater {
            model: all.letters
            Label {
                required property string modelData
                width: 22; height: Math.min(24, view.height / all.letters.length)
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                font.pixelSize: height < 16 ? 11 : 13
                color: letterHover.hovered ? Theme.accent : Theme.textDim
                HoverHandler { id: letterHover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: {
                        const i = all.apps.findIndex(a => a.name.charAt(0).toUpperCase() === modelData);
                        all.picked(i);
                        view.positionViewAtIndex(i, GridView.Beginning);
                    }
                }
            }
        }
    }
}
