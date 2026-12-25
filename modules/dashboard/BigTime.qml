// The time and date in one of several looks. "plain": large figures. "block": the same on a solid accent block that runs off the
// corner of the screen. "hexagons": the hour, the minutes with the seconds running round them, and the weather, as a honeycomb.
// "dial": hands on a hexagon. Any other look is a clock of the lock screen (utils/LockStyles.js).
import QtQuick
import qs.components
import qs.config
import qs.modules.lock
import qs.services

Item {
    id: big
    property string look: "plain"
    property date date
    property size room                       // the most it may take
    readonly property bool hexed: look === "hexagons"
    readonly property bool block: look === "block"
    readonly property bool figured: look === "plain" || block
    readonly property bool other: !hexed && !figured
    readonly property bool beside: hexed || look === "dial" || look === "stacked" || look.startsWith("analog")      // the date stands beside the clock, not under it
    readonly property Item face: hexed ? comb : figured ? figures : shared
    readonly property real tall: comb.cell * 1.75
    readonly property var parts: Qt.formatTime(date, Settings.timeFormat).replace(/ ?[AP]\.?M\.?$/i, "").split(":")
    readonly property color ink: block ? Theme.textOnAccent : Theme.text
    readonly property string sky: Weather.ready ? Weather.fmt(Weather.temperature) + " " + Weather.sky.text : ""
    implicitWidth: beside ? face.width + 48 + words.width : Math.max(face.width, words.width)
    implicitHeight: beside ? face.height : words.y + words.height + (block ? 24 : 0)

    CutShape {      // off the top and the left of the screen
        visible: big.block
        readonly property int off: 120
        x: -off; y: -off; width: off + big.implicitWidth + 72; height: off + big.implicitHeight + 8
        bottomRight: 96; fill: Theme.accent
    }
    Label {
        id: figures
        visible: big.figured
        x: -font.pixelSize * 0.045; height: font.pixelSize * 0.86; verticalAlignment: Text.AlignVCenter
        text: big.parts.join(":"); color: big.ink; font.family: Theme.fontTitle
        font.pixelSize: Math.max(64, Math.min(280, Math.round(big.room.width * 0.26)))
    }

    Item {
        id: comb
        visible: big.hexed
        readonly property real cell: Math.max(96, Math.min(270, big.room.height * 0.27, big.room.width * 0.27))
        readonly property real gap: cell * 0.05
        readonly property real step: cell * 0.866 + gap
        width: step * 2; height: cell * 1.75 + gap
        Hex {
            size: comb.cell; fill: Theme.accent
            Label { anchors.centerIn: parent; text: big.parts[0]; color: Theme.textOnAccent; font.family: Theme.fontTitle; font.pixelSize: Math.max(64, Math.round(comb.cell * 0.5)) }
        }
        Hex {
            x: comb.step; size: comb.cell; fill: Theme.surfaceHigh
            Label { anchors.centerIn: parent; text: big.parts[1] ?? ""; font.family: Theme.fontTitle; font.pixelSize: Math.max(64, Math.round(comb.cell * 0.5)) }
            HexRing { anchors.centerIn: parent; size: comb.cell - lineWidth; lineWidth: Math.max(4, comb.cell * 0.03); value: big.date.getSeconds() / 60 }
        }
        Hex {
            x: comb.step / 2; y: comb.cell * 0.75 + comb.gap * 0.866; size: comb.cell; fill: Theme.surfaceHigh
            visible: Weather.ready
            Column {
                anchors.centerIn: parent
                Icon { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.sky.icon; size: comb.cell * 0.3; color: Theme.accent }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: Weather.fmt(Weather.temperature); font.family: Theme.fontTitle; font.pixelSize: comb.cell > 180 ? 44 : 28 }
            }
        }
    }

    Item {
        id: shared
        // As large as fits: as high as the honeycomb, the wide ones half of that.
        readonly property real fit: !other.item ? 1 : Math.min(big.tall * (big.beside ? 1 : 0.6) / Math.max(1, other.item.implicitHeight), big.room.width / Math.max(1, other.item.implicitWidth))
        visible: big.other
        width: (other.item?.implicitWidth ?? 0) * fit; height: (other.item?.implicitHeight ?? 0) * fit
        Loader {
            id: other
            scale: shared.fit; transformOrigin: Item.TopLeft
            sourceComponent: !big.other ? null : big.look === "dial" ? dial : clock
            Component { id: dial; HexDial { implicitWidth: width; implicitHeight: height; date: big.date } }
            Component { id: clock; LockClock { style: big.look; date: big.date; is12: Settings.region.clock === "12"; showDate: false } }
        }
    }

    Column {
        id: words
        x: big.beside ? big.face.width + 48 : 0
        y: big.beside ? ((big.hexed ? comb.cell : big.face.height) - height) / 2 : big.face.height
        // Beside a clock the day stands above the date.
        Label { visible: big.beside; height: 56; verticalAlignment: Text.AlignVCenter; text: Qt.formatDate(big.date, "dddd"); font.family: Theme.fontTitle; font.pixelSize: 44 }
        Label { height: big.beside ? 40 : 64; verticalAlignment: Text.AlignVCenter; text: Qt.formatDate(big.date, big.beside ? "d MMMM" : "dddd d MMMM"); color: big.ink
                font.family: Theme.fontTitle; font.pixelSize: big.beside ? 28 : 44 }
        Label { visible: text !== ""; height: 32; text: big.hexed ? (Weather.ready ? Weather.sky.text : "") : big.sky; font.pixelSize: 22; color: big.block ? big.ink : Theme.textDim }
    }
}
