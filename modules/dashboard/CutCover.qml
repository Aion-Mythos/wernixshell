// Cover art with two cut corners, like the drawer, and a hexagon with a note when there is none.
import QtQuick
import QtQuick.Effects
import qs.components
import qs.services

CutShape {
    id: cover
    property url source
    property real cut: 56
    topRight: cut; bottomRight: cut
    fill: art.status === Image.Ready ? "transparent" : Theme.surface

    CutShape { id: mask; anchors.fill: parent; topRight: cover.cut; bottomRight: cover.cut; visible: false; layer.enabled: true }
    Image {
        id: art
        anchors.fill: parent
        source: cover.source
        cache: false                 // a cached download shared with the shell before a reload crashes Qt when the player closes
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: status === Image.Ready
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }
    }
    Hex {
        visible: art.status === Image.Null || art.status === Image.Error
        anchors.centerIn: parent; size: Math.min(220, cover.height * 0.6); fill: Theme.surfaceHigh
        Icon { anchors.centerIn: parent; text: "music_note"; size: parent.size * 0.4; color: Theme.textDim }
    }
}
