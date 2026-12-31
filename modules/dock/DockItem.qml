// One app in the dock: its icon, and under it a mark while it runs (a hexagon) or has the focus (a bar).
// A badge at its corner counts its unread notifications. Left click opens or focuses it, right click pins or unpins it.
import QtQuick
import qs.components
import qs.services
import "../../utils/Badges.js" as Badges

Item {
    id: root
    property int size: 56
    property string name
    property string iconName
    property bool running
    property bool focused
    property bool marks: true
    property int unread: 0
    readonly property alias hovered: over.containsMouse
    signal clicked()
    signal pinClicked()

    width: size; height: size
    Accessible.role: Accessible.Button
    Accessible.name: Badges.spoken(name, unread) + (focused ? ", focused" : running ? ", running" : "")
    Accessible.onPressAction: clicked()

    CutShape {
        anchors.fill: parent
        topLeft: 12; bottomRight: 12
        fill: over.containsMouse ? Theme.surfaceHigh : "transparent"
    }
    AppIcon { id: picture; anchors { centerIn: parent; verticalCenterOffset: -4 } size: root.size - 20; iconName: root.iconName; label: root.name }
    AppBadge { icon: picture; count: root.unread }
    Hex {
        visible: root.marks && root.running && !root.focused
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 }
        size: 7; fill: Theme.textDim
    }
    Rectangle {
        visible: root.marks && root.focused
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 }
        width: 18; height: 4; color: Theme.accent
    }
    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton ? root.pinClicked() : root.clicked()
    }
}
