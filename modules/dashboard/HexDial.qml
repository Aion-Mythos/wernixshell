// A clock with hands on a hexagon. The marks stand along its sides, so the corners are 12, 2, 4, 6, 8 and 10.
import QtQuick
import qs.components
import qs.services

Item {
    id: dial
    property real size: 400
    property date date
    readonly property real minutes: date.getMinutes() + date.getSeconds() / 60
    width: size * 0.866; height: size
    Hex { size: dial.size; fill: Theme.surfaceHigh }
    Repeater {
        model: 12
        Item {
            required property int index
            readonly property bool corner: index % 2 === 0
            anchors.centerIn: parent
            rotation: index * 30
            Rectangle { antialiasing: true; x: -width / 2; y: -dial.size * (parent.corner ? 0.5 : 0.433) + dial.size * 0.045; width: dial.size * (parent.corner ? 0.022 : 0.012); height: dial.size * (parent.corner ? 0.07 : 0.045)
                        color: parent.corner ? Theme.accent : Theme.textDim }
        }
    }
    Repeater {      // hour, minute, second: how far round, how long, how thick
        model: [{ turn: (dial.date.getHours() % 12 + dial.minutes / 60) * 30, long: 0.23, thick: 0.045, ink: Theme.accent },
                { turn: dial.minutes * 6, long: 0.34, thick: 0.028, ink: Theme.text },
                { turn: dial.date.getSeconds() * 6, long: 0.36, thick: 0.008, ink: Theme.textDim }]
        Item {
            required property var modelData
            anchors.centerIn: parent
            rotation: modelData.turn
            Rectangle { antialiasing: true; x: -width / 2; y: -dial.size * parent.modelData.long; width: dial.size * parent.modelData.thick; height: dial.size * (parent.modelData.long + 0.04); color: parent.modelData.ink }
        }
    }
    Hex { anchors.centerIn: parent; size: dial.size * 0.07; fill: Theme.accent }
}
