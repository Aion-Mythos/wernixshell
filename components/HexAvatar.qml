// Your face cropped to a hexagon with an accent outline; a person icon when there is no picture.
import QtQuick
import QtQuick.Effects
import qs.services

Item {
    id: av
    property url source
    property real size: 200
    width: size * 0.866 + 8; height: size + 8
    Image { id: img; anchors.fill: parent; source: av.source; cache: false; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(512, 512); visible: false }
    Hex { id: mask; size: av.size; anchors.centerIn: parent; layer.enabled: true; visible: false }
    MultiEffect { anchors.centerIn: parent; width: mask.width; height: mask.height; source: img; maskEnabled: true; maskSource: mask; visible: img.status === Image.Ready }
    Hex { anchors.centerIn: parent; size: av.size; fill: img.status === Image.Ready ? "transparent" : Theme.surfaceHigh; line: Theme.accent; lineWidth: 3 }
    Icon { anchors.centerIn: parent; text: "person"; size: av.size * 0.35; color: Theme.textDim; visible: img.status !== Image.Ready }
}
