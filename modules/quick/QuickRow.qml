// One result in Quick, KRunner density: the source icon, the title with the matched letters picked out, and a dim one-line
// subtitle. The selected row (a neutral wash) also shows its action buttons at the right. A click runs the default
// action; a click on a button runs that button's action.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: row
    required property var item
    property bool selected: false
    property bool armed: false                 // a risky command waiting for its second Enter
    property int actionFocus: -1               // which action button Tab is on (-1: none, Enter runs the default)
    signal activated()
    signal actionTriggered(string id)
    signal hovered(real sx, real sy)

    height: 42
    radius: Theme.radius(10)
    color: armed ? Qt.alpha(Theme.error, 0.14) : selected ? Qt.alpha(Theme.text, 0.09) : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.dur(90) } }

    property int hoverAction: -1
    readonly property var buttons: selected ? item.actions ?? [] : []
    readonly property int labelled: actionFocus >= 0 ? actionFocus : hoverAction
    readonly property string subtitle: armed ? "Press Enter again to run it" : labelled >= 0 && buttons[labelled] ? buttons[labelled].label : item.sub ?? ""

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: mouse => { const p = row.mapToItem(null, mouse.x, mouse.y); row.hovered(p.x, p.y); }   // the island ignores it unless the pointer really moved
        onClicked: row.activated()
    }

    QuickIcon { x: 14; anchors.verticalCenter: parent.verticalCenter; item: row.item; selected: row.selected }
    Column {
        x: 48; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 48 - (row.buttons.length > 0 ? row.buttons.length * 32 + 12 : 14)
        spacing: 1
        HighlightText {
            width: parent.width
            plain: row.item.title ?? ""; hits: row.item.hl ?? []
            font.family: row.item.mono ? Theme.fontMono : Theme.font
            font.pixelSize: row.item.source === "calc" ? 15 : 14
            font.weight: row.item.source === "calc" ? Font.DemiBold : Font.Normal
            opacity: row.item.hint ? 0.8 : 1
        }
        Label {
            visible: text !== ""
            width: parent.width; text: row.subtitle; elide: Text.ElideMiddle
            color: row.armed ? Theme.error : row.labelled >= 0 ? Theme.text : Theme.textDim; font.pixelSize: 11
        }
    }
    Row {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 2
        Repeater {
            model: row.buttons
            QuickAction {
                required property var modelData
                required property int index
                icon: modelData.icon
                focused: row.actionFocus === index
                onTriggered: row.actionTriggered(modelData.id)
                onHoverChanged: over => { if (over) row.hoverAction = index; else if (row.hoverAction === index) row.hoverAction = -1; }
            }
        }
    }
}
