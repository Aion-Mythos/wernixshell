// Everything in the bar, for all six styles and all four screen edges. It is laid out for a 36 px bar and scaled to
// fit, so everything grows together. The preview in Settings shows this same item.
//   islands: three groups joined to the screen edge, the outer two in the corners. pill, floating, straight: one backing (BarBacking) behind the three groups.
//   dock: everything in one centred capsule. notch: the dock, joined to the screen edge.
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

        BarBacking { visible: ["pill", "floating", "straight"].includes(bar.style); anchors.fill: parent }
        Loader {
            anchors.fill: parent
            sourceComponent: bar.style === "dock" || bar.style === "notch" ? together : apart
        }
    }

    Component { id: apart
        Item {
            id: ends
            readonly property int inset: ({ pill: 6, floating: 14 })[bar.style] ?? 0          // from the ends of the screen
            Island {
                x: bar.vertical ? (parent.width - width) / 2 : ends.inset
                y: bar.vertical ? ends.inset : (parent.height - height) / 2
                first: true; padding: bar.style === "islands" ? 10 : 6
                BarStart {}
            }
            Island { anchors.centerIn: parent; padding: 14; Clock {} }
            Island {
                x: bar.vertical ? (parent.width - width) / 2 : parent.width - width - ends.inset
                y: bar.vertical ? parent.height - height - ends.inset : (parent.height - height) / 2
                last: true; padding: bar.style === "islands" ? 10 : 6
                BarEnd {}
            }
        }
    }

    Component { id: together
        Item {
            Island { anchors.centerIn: parent; padding: 8; spacing: 16; BarStart {} Clock {} BarEnd {} }
        }
    }
}
