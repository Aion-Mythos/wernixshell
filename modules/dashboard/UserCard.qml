// You and your computer: your picture (~/.face, a person icon when there is none), your name, the machine, how long it has been
// on and what it runs, with buttons to lock, for the power menu and for Settings. Press the picture to choose another one.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.services

Item {
    id: card
    property var info: ({})                  // read once, when the dashboard opens
    Process {
        running: true
        command: ["sh", "-c", `
            . /etc/os-release
            echo "name=$(getent passwd "$(id -u)" | cut -d: -f5 | cut -d, -f1)"
            echo "user=$(id -un)"
            echo "host=$(uname -n)"
            echo "os=$PRETTY_NAME"
            echo "kernel=$(uname -r)"
            echo "model=$(cat /sys/devices/virtual/dmi/id/product_name 2>/dev/null)"
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                for (const line of text.split("\n")) { const i = line.indexOf("="); if (i > 0) out[line.slice(0, i)] = line.slice(i + 1).trim(); }
                card.info = out;
            }
        }
    }
    FileView { id: file; path: Paths.home + "/.face"; printErrors: false; watchChanges: true; onFileChanged: reload() }

    HexAvatar {
        id: picture
        size: parent.height - (card.height > 200 ? 10 : 30)
        source: file.loaded ? Paths.url(file.path) + "#" + DashboardState.faceVersion : ""
        activeFocusOnTab: true
        function choose() { DashboardState.picking = true; }
        Keys.onReturnPressed: choose()
        Keys.onSpacePressed: choose()
        Hex {      // what a press does
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            visible: over.hovered || picture.activeFocus; size: 52; fill: Theme.accent
            Icon { anchors.centerIn: parent; text: "add_a_photo"; size: 22; color: Theme.textOnAccent }
        }
        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: picture.choose() }
    }
    Column {
        anchors { left: picture.right; leftMargin: card.height > 200 ? 28 : 20; right: parent.right; top: parent.top; topMargin: 4 }
        Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: card.info.name || card.info.user || ""; font.family: Theme.fontTitle; font.pixelSize: 44 }
        Label { width: parent.width; height: 24; elide: Text.ElideRight; textFormat: Text.PlainText; font.pixelSize: 15
                text: [card.info.host, SystemStats.uptime && "on for " + SystemStats.uptime].filter(x => x).join(", ") }
        Label { width: parent.width; height: 20; elide: Text.ElideRight; textFormat: Text.PlainText; color: Theme.textDim; text: [card.info.os, card.info.kernel].filter(x => x).join(", ") }
        Label { width: parent.width; height: 20; visible: card.height > 200; elide: Text.ElideRight; textFormat: Text.PlainText; color: Theme.textDim; text: card.info.model ?? "" }
    }
    Row {
        anchors { left: picture.right; leftMargin: card.height > 200 ? 28 : 20; bottom: parent.bottom; bottomMargin: 6 }
        spacing: 8
        CardButton { icon: "lock"; text: "Lock"; onPressed: { DashboardState.close(); Quickshell.execDetached(Actions.all[0].cmd); } }
        CardButton { icon: "power_settings_new"; text: "Power"; onPressed: SessionState.open = true }
        CardButton { icon: "settings"; text: "Settings"; onPressed: { DashboardState.close(); SettingsState.open = true; } }
    }
}
