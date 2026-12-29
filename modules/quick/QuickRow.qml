// One result in Quick: the source icon, the title with the matched letters picked out, and a dim one-line subtitle. The
// selected row lies on a lighter block with an accent edge and also shows its action buttons at the right. A click runs the default action;
// a click on a button runs that button's action. A session action has to be held instead.
import QtQuick
import qs.components
import qs.services

CutShape {
    id: row
    required property var item
    property bool selected: false
    property bool armed: false                 // a risky command waiting for its second Enter
    property int actionFocus: -1               // which action button Tab is on (-1: none, Enter runs the default)
    property alias keyDown: hold.keyDown
    readonly property bool power: !!item.action
    signal confirmed()
    signal activated()
    signal actionTriggered(string id)
    signal hovered(real sx, real sy)

    readonly property color ink: hold.progress > 0.25 ? Theme.c("onError") : armed ? Theme.background : Theme.text
    readonly property color dim: armed || hold.progress > 0.25 ? Qt.alpha(ink, 0.8) : Theme.textDim

    height: 54
    fill: armed ? Theme.error : selected ? Theme.surfaceHigh : "transparent"
    topRight: 14

    property int hoverAction: -1
    readonly property var buttons: selected ? item.actions ?? [] : []
    readonly property int labelled: actionFocus >= 0 ? actionFocus : hoverAction
    readonly property string subtitle: armed ? "Press Enter again to run it" : labelled >= 0 && buttons[labelled] ? buttons[labelled].label : item.sub ?? ""

    Accessible.role: power ? Accessible.Button : Accessible.NoRole
    Accessible.name: power ? item.title : ""
    Accessible.onPressAction: if (power) row.confirmed()

    HoldFill {
        id: hold
        fill: Theme.error; topRight: row.topRight
        held: row.power && hit.pressed && hit.containsMouse
        onDone: row.confirmed()
    }
    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        onPositionChanged: mouse => { const p = row.mapToItem(null, mouse.x, mouse.y); row.hovered(p.x, p.y); }   // the tongue ignores it unless the pointer really moved
        onClicked: row.activated()
    }

    Rectangle { visible: row.selected && !row.armed; width: 3; height: parent.height; color: Theme.accent }
    QuickIcon { x: 16; anchors.verticalCenter: parent.verticalCenter; item: row.item; ink: row.armed || hold.progress > 0.25 ? row.ink : row.selected ? Theme.accent : row.item.risky ? Theme.error : Theme.textDim }
    Column {
        x: 56; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 56 - (row.buttons.length > 0 ? row.buttons.length * 40 + 20 : 16)
        spacing: 2
        HighlightText {
            width: parent.width
            plain: row.item.title ?? ""; hits: row.item.hl ?? []
            color: row.ink; mark: row.armed || hold.progress > 0.25 ? row.ink : Theme.accent
            font.family: row.item.source === "calc" ? Theme.fontTitle : row.item.mono ? Theme.fontMono : Theme.font
            font.pixelSize: row.item.source === "calc" ? 22 : 15
            opacity: row.item.hint ? 0.8 : 1
        }
        Label {
            visible: text !== ""
            width: parent.width; text: row.subtitle; elide: Text.ElideMiddle
            color: row.labelled >= 0 ? row.ink : row.dim; font.pixelSize: 13
        }
    }
    Row {
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 4
        Repeater {
            model: row.buttons
            QuickAction {
                required property var modelData
                required property int index
                icon: modelData.icon
                ink: row.ink; under: row.fill
                focused: row.actionFocus === index
                onTriggered: row.actionTriggered(modelData.id)
                onHoverChanged: over => { if (over) row.hoverAction = index; else if (row.hoverAction === index) row.hoverAction = -1; }
            }
        }
    }
}
