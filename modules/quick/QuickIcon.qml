// The picture at the left of a Quick result: the app's icon, a thumbnail for pictures, the emoji itself, or a quiet
// neutral tile with a line icon (folders, settings, windows, commands). Neutral on purpose: only matched letters use the accent.
import QtQuick
import QtQuick.Effects
import qs.components
import qs.services

Item {
    id: icon
    required property var item
    property int size: 32
    implicitWidth: size
    implicitHeight: size
    readonly property bool showsThumb: (item.thumb ?? "") !== ""
    readonly property bool isApp: (item.iconName ?? "") !== "" && (item.glyph ?? "") === ""

    Rectangle {      // the neutral tile behind glyphs, emoji and thumbnails while they load
        anchors.fill: parent
        visible: !icon.isApp
        radius: Theme.radius(icon.size * 0.28)
        color: icon.item.risky ? Qt.alpha(Theme.error, 0.16) : Qt.alpha(Theme.text, 0.08)
    }
    AppIcon {
        visible: icon.isApp
        anchors.fill: parent
        size: icon.size
        iconName: icon.item.iconName ?? ""; label: icon.item.title ?? ""
    }
    Icon {
        visible: !icon.isApp && !icon.showsThumb && (icon.item.emoji ?? "") === ""
        anchors.centerIn: parent
        text: icon.item.glyph ?? ""; size: icon.size * 0.62
        color: icon.item.risky ? Theme.error : Theme.textDim
    }
    Text {
        visible: (icon.item.emoji ?? "") !== ""
        anchors.centerIn: parent
        text: icon.item.emoji ?? ""; font.pixelSize: icon.size * 0.62
    }
    Item {           // a picture, with rounded corners
        anchors.fill: parent
        visible: icon.showsThumb && thumb.status === Image.Ready
        Image {
            id: thumb
            anchors.fill: parent
            visible: false
            layer.enabled: true
            source: icon.showsThumb ? "file://" + icon.item.thumb : ""
            sourceSize.width: icon.size * 2; sourceSize.height: icon.size * 2
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Rectangle { id: mask; anchors.fill: parent; radius: Theme.radius(icon.size * 0.28); visible: false; layer.enabled: true }
        MultiEffect { anchors.fill: parent; source: thumb; maskEnabled: true; maskSource: mask }
    }
}
