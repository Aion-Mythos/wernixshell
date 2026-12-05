// The small picture at the left of a Quick result: a line icon for the kind of thing it is (file type, folder, settings,
// calculator, clipboard, terminal, web), the app icon of a window, or the emoji itself. No tile, no thumbnail.
import QtQuick
import qs.components
import qs.services

Item {
    id: icon
    required property var item
    property bool selected: false
    property int size: 22
    implicitWidth: size
    implicitHeight: size
    readonly property bool isEmoji: (item.emoji ?? "") !== ""
    readonly property bool isApp: !isEmoji && (item.iconName ?? "") !== "" && (item.glyph ?? "") === ""

    AppIcon {
        visible: icon.isApp
        anchors.fill: parent
        size: icon.size
        iconName: icon.item.iconName ?? ""; label: icon.item.title ?? ""
    }
    Icon {
        visible: !icon.isApp && !icon.isEmoji
        anchors.centerIn: parent
        text: icon.item.glyph ?? ""; size: icon.size
        color: icon.item.risky ? Theme.error : icon.selected ? Theme.text : Theme.textDim
        Behavior on color { ColorAnimation { duration: Theme.dur(90) } }
    }
    Text {
        visible: icon.isEmoji
        anchors.centerIn: parent
        text: icon.item.emoji ?? ""; font.pixelSize: icon.size * 0.9; color: Theme.text
    }
}
