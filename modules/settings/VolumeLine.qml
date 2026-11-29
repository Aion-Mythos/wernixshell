// One audio volume line: mute button (the icon), slider and percentage. `node` is a Pipewire node with `.audio`.
import QtQuick
import qs.components

Row {
    id: line
    required property var node
    property string glyph: "volume_up"      // icon when not muted (mic uses "mic")
    spacing: 10

    Icon {
        text: line.node.audio.muted ? "volume_off" : line.glyph
        anchors.verticalCenter: parent.verticalCenter
        MouseArea { anchors.fill: parent; onClicked: line.node.audio.muted = !line.node.audio.muted }
    }
    Slider {
        width: 200
        value: line.node.audio.volume
        anchors.verticalCenter: parent.verticalCenter
        onMoved: v => line.node.audio.volume = v
    }
    Label { text: Math.round(line.node.audio.volume * 100) + "%"; width: 40; anchors.verticalCenter: parent.verticalCenter }
}
