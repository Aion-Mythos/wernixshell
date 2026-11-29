// A ring of dots around something (the cover art). It turns slowly while `spinning` is on, so music looks alive.
import QtQuick
import qs.services

Item {
    id: ring
    property bool spinning: false
    property int count: 44
    property color colour: Theme.accent
    property var levels: []                 // 0..1 per dot (from CavaFeed); the dots swell and move outwards with the music
    RotationAnimator on rotation { from: 0; to: 360; duration: 40000; loops: Animation.Infinite; running: ring.spinning }
    Repeater {
        model: ring.count
        Rectangle {
            required property int index
            readonly property real a: index / ring.count * Math.PI * 2
            readonly property real level: ring.levels[index % Math.max(1, ring.levels.length)] ?? 0
            width: (index % 4 === 0 ? 6 : 4) + level * 6; height: width; radius: width / 2
            color: ring.colour; opacity: (index % 4 === 0 ? 0.9 : 0.45) + level * 0.1
            x: ring.width / 2 + Math.cos(a) * (ring.width / 2 - 10 + level * 8) - width / 2
            y: ring.height / 2 + Math.sin(a) * (ring.height / 2 - 10 + level * 8) - height / 2
            Behavior on width { NumberAnimation { duration: 60 } }
        }
    }
}
