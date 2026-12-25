// The name of the window you are in. Not in a vertical bar (there is no room) nor on an empty workspace. Click for the
// workspace overview. Off by default: Settings > Bar.
import QtQuick
import Quickshell.Hyprland
import qs.components
import qs.config
import qs.services

BarButton {
    property int room: 270                    // the most it may take
    readonly property string title: Hyprland.activeToplevel?.title ?? ""
    visible: Settings.bar.title && !Theme.barVertical && title !== "" && room > 60
    onClicked: OverviewState.toggle()
    Label { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; color: Theme.barDim; textFormat: Text.PlainText
            width: Math.max(0, Math.min(implicitWidth, 260, room - 10)); elide: Text.ElideRight; text: title }
}
