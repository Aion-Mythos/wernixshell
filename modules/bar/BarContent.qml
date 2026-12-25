// Everything in the bar, for all styles (utils/BarStyles.js) and all four screen edges. It is laid out for a 36 px bar and
// scaled to fit, so everything grows together. The preview in Settings shows this same item.
import QtQuick
import qs.config
import qs.services

Item {
    id: bar
    readonly property bool vertical: Theme.barVertical
    readonly property string style: Settings.bar.style
    readonly property real unit: Theme.barHeight / 36

    Item {
        id: area
        width: bar.vertical ? 36 : bar.width / bar.unit             // layout size in "36 px bar" units
        height: bar.vertical ? bar.height / bar.unit : 36
        scale: bar.unit
        transformOrigin: Item.TopLeft

        BarBacking { visible: ["rail", "frame", "slate"].includes(bar.style); anchors.fill: parent }
        Loader {
            anchors.fill: parent
            sourceComponent: bar.style === "blade" ? together : apart
        }
    }

    readonly property int nextRoom: Math.min(220, area.width * 0.16)        // for the title of what is next

    Component { id: apart
        Item {
            Island {
                id: start
                x: bar.vertical ? (parent.width - width) / 2 : 0
                y: bar.vertical ? 0 : (parent.height - height) / 2
                first: true; padding: 6
                BarStart { room: (bar.vertical ? middle.y : middle.x) - start.padding * 2 - 12 }
            }
            Island { id: middle; anchors.centerIn: parent; padding: 14; BarMiddle { room: bar.nextRoom } }
            Island {
                x: bar.vertical ? (parent.width - width) / 2 : parent.width - width
                y: bar.vertical ? parent.height - height : (parent.height - height) / 2
                last: true; padding: 6
                BarEnd {}
            }
        }
    }

    Component { id: together
        Item {
            id: whole
            Island {
                anchors.centerIn: parent; padding: 16; spacing: 16
                BarStart { room: bar.vertical ? whole.height - middle.height - end.height - 80 : whole.width - middle.width - end.width - 80 }
                BarMiddle { id: middle; room: bar.nextRoom }
                BarEnd { id: end }
            }
        }
    }
}
