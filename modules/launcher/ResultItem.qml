// One tall row: icon, name with the matched letters marked, a dim line under it. The selected row is a solid accent block
// that offers "New window" for a running app and a button for everything else you can do with it. A session action has to be
// held (pointer or Enter).
import QtQuick
import qs.components
import qs.services

CutShape {
    id: row
    required property var item          // a launcher item, see services/LauncherSearch
    property bool selected: false
    property alias keyDown: hold.keyDown
    readonly property bool power: item.kind === "action"
    signal confirmed()
    signal activated()
    signal hovered()
    signal newWindow()
    signal menuRequested(real x, real y)

    readonly property color ink: hold.progress > 0.25 ? Theme.c("onError") : selected ? Theme.textOnAccent : Theme.text
    readonly property color dim: selected || hold.progress > 0.25 ? Qt.alpha(ink, 0.8) : Theme.textDim

    height: 64
    fill: selected ? Theme.accent : "transparent"
    topRight: 16

    Accessible.role: power ? Accessible.Button : Accessible.NoRole
    Accessible.name: power ? item.name : ""
    Accessible.onPressAction: if (power) row.confirmed()

    HoldFill {
        id: hold
        fill: Theme.error; topRight: row.topRight
        held: row.power && hit.containsMouse && (hit.pressedButtons & Qt.LeftButton) !== 0
        onDone: row.confirmed()
    }
    MouseArea {
        id: hit
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: row.hovered()
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                const p = row.mapToItem(null, mouse.x, mouse.y);
                row.menuRequested(p.x, p.y);
            } else row.activated();
        }
    }

    AppIcon {
        id: icon
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
        size: 36
        iconName: row.item.iconName ?? ""; glyph: row.item.glyph ?? ""; label: row.item.name
    }
    Column {
        anchors { left: icon.right; leftMargin: 14; right: side.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        HighlightText {
            plain: row.item.name; hits: row.item.hl; width: parent.width
            color: row.ink; mark: row.selected ? Theme.textOnAccent : Theme.accent
            font.family: row.item.kind === "calc" ? Theme.fontTitle : Theme.font
            font.pixelSize: row.item.kind === "calc" ? 22 : 15
        }
        Label { visible: text !== ""; width: parent.width; text: row.item.sub; textFormat: Text.PlainText; elide: Text.ElideRight
                color: row.dim; font.pixelSize: 13 }
    }
    Row {
        id: side
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: 6
        Hex {      // running
            anchors.verticalCenter: parent.verticalCenter
            visible: row.item.kind === "app" && row.item.windows.length > 0 && !row.selected
            size: 10; fill: Theme.accent
        }
        LauncherButton {
            visible: row.selected && row.item.kind === "app" && row.item.windows.length > 0
            icon: "add"; text: "New"; ink: row.ink
            onClicked: row.newWindow()
        }
        LauncherButton {
            visible: row.selected && row.item.entry !== null
            icon: "tune"; ink: row.ink
            Accessible.name: "Actions"
            onClicked: { const p = row.mapToItem(null, row.width, 0); row.menuRequested(p.x, p.y); }
        }
    }
}
