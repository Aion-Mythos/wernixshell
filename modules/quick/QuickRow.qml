// One result in Quick: picture, title with the matched letters picked out, a dim second line, and on the right a hint
// of what Enter does (while selected) or how old a file is. The selected row is a neutral wash, not an accent block.
import QtQuick
import qs.components
import qs.services
import "../../utils/QuickMatch.js" as Match

Rectangle {
    id: row
    required property var item
    property bool selected: false
    property bool armed: false                 // a risky command waiting for its second Enter
    signal activated()
    signal hovered(real sx, real sy)
    signal contextRequested(real x, real y)

    height: 52
    radius: Theme.radius(10)
    color: armed ? Qt.alpha(Theme.error, 0.14) : selected ? Qt.alpha(Theme.text, 0.09) : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.dur(90) } }

    opacity: item.hint ? 0.72 : 1
    readonly property string meta: item.source === "files" && item.mtime ? Match.ago(item.mtime, Date.now()) : ""
    readonly property string subtitle: armed ? "Press Enter again to run it" : item.sub ?? ""

    Rectangle {      // the accent mark of the selected row, like the Settings sidebar
        x: 2; anchors.verticalCenter: parent.verticalCenter
        width: 3; height: row.selected ? 20 : 0; radius: 1.5
        color: row.armed ? Theme.error : Theme.accent
        Behavior on height { NumberAnimation { duration: Theme.dur(140); easing.type: Easing.OutCubic } }
    }
    QuickIcon { x: 12; anchors.verticalCenter: parent.verticalCenter; item: row.item }
    Column {
        x: 56; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 56 - right.width - 22
        spacing: 1
        HighlightText {
            width: parent.width
            plain: row.item.title ?? ""; hits: row.item.hl ?? []
            font.family: row.item.mono ? Theme.fontMono : Theme.font
            font.pixelSize: row.item.source === "calc" ? 17 : 14
            font.weight: row.item.source === "calc" ? Font.DemiBold : Font.Normal
        }
        Label {
            visible: text !== ""
            width: parent.width; text: row.subtitle; elide: Text.ElideMiddle
            color: row.armed ? Theme.error : Theme.textDim; font.pixelSize: 12
        }
    }
    Row {
        id: right
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 8
        Label { visible: !row.selected && row.meta !== ""; anchors.verticalCenter: parent.verticalCenter; text: row.meta; color: Theme.textDim; font.pixelSize: 11; opacity: 0.85 }
        QuickKey { visible: row.selected; anchors.verticalCenter: parent.verticalCenter; icon: "keyboard_return" }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPositionChanged: mouse => { const p = row.mapToItem(null, mouse.x, mouse.y); row.hovered(p.x, p.y); }   // the panel ignores it unless the pointer really moved
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                const p = row.mapToItem(null, mouse.x, mouse.y);
                row.contextRequested(p.x, p.y);
            } else row.activated();
        }
    }
}
