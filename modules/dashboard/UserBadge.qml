// Your profile picture and name on the dashboard, reusing the same avatar and display name as the lock screen.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

Row {
    id: badge
    property bool roomy: true
    readonly property string name: Settings.lock.displayName !== "" ? Settings.lock.displayName : (Quickshell.env("USER") ?? "")
    spacing: roomy ? 16 : 10
    opacity: hover.hovered ? 0.85 : 1

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler {
        onTapped: {
            DashboardState.open = false;
            SettingsState.query = "";
            SettingsState.page = SettingsIndex.pageIndex("LockStudio");
            SettingsState.open = true;
        }
    }

    HexAvatar {
        anchors.verticalCenter: parent.verticalCenter
        size: badge.roomy ? 56 : 44
        source: Paths.url(Paths.home + "/.face")
    }
    Label {
        anchors.verticalCenter: parent.verticalCenter
        text: badge.name
        textFormat: Text.PlainText
        font.family: Theme.fontTitle
        font.pixelSize: badge.roomy ? 28 : 22
        color: Theme.text
        elide: Text.ElideRight
    }
}
