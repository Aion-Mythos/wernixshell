// Your face cropped to a hexagon with an accent outline. Shows nothing until the image has loaded.
import QtQuick
import QtQuick.Effects

Item {
    id: av
    property url source
    property real size: 220
    property color accent: "#63A19C"
    width: size * 0.866 + 8; height: size + 8
    visible: img.status === Image.Ready
    Image { id: img; anchors.fill: parent; source: av.source; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(512, 512); visible: false }
    Hex { id: mask; size: av.size; anchors.centerIn: parent; layer.enabled: true; visible: false }
    MultiEffect { anchors.centerIn: parent; width: mask.width; height: mask.height; source: img; maskEnabled: true; maskSource: mask }
    Hex { anchors.centerIn: parent; size: av.size; fill: "transparent"; line: av.accent; lineWidth: 3 }
}
