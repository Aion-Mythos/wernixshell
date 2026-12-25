// Cuts two opposite corners off the item it is in (a picture, a preview), so what is behind shows through them.
//   Rectangle { ...; CutCorners {} }
import QtQuick
import QtQuick.Effects
import QtQuick.Window
import qs.services

Item {
    id: cuts
    property real size: 18
    readonly property real sharp: SettingsState.uiScale * Screen.devicePixelRatio         // Settings scales its pages up
    readonly property size pixels: Qt.size(Math.max(1, Math.ceil(width * sharp)), Math.max(1, Math.ceil(height * sharp)))
    anchors.fill: parent

    CutShape { id: mask; anchors.fill: parent; topRight: cuts.size; bottomLeft: cuts.size; visible: false; layer { enabled: true; smooth: true; textureSize: cuts.pixels } }
    Component {
        id: cutting
        MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }
    }
    Component.onCompleted: {
        parent.layer.effect = cutting;
        parent.layer.textureSize = Qt.binding(() => cuts.pixels);
        parent.layer.enabled = true;
    }
}
