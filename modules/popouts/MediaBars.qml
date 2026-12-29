import QtQuick
import qs.services

// Port of Gnomon's Bars.qml using Wernixshell's Blade and theme colors.
Item {
    id: root
    property var values: []
    property real max: 1
    property int count: 48
    property color tint: Qt.alpha(Theme.text, 0.5)
    property color nowTint: Theme.accent
    readonly property real lean: 0.46 * height / 2
    readonly property real pitch: (width - 2 * lean) / count
    Repeater {
        model: root.count
        Blade {
            required property int index
            readonly property real v: root.values[root.values.length - root.count + index] ?? 0
            x: root.lean + index * root.pitch
            width: Math.max(2, root.pitch - 2)
            height: Math.max(2, Math.min(1, v / root.max) * root.height)
            y: root.height - height
            color: index === root.count - 1 ? root.nowTint : root.tint
        }
    }
}
