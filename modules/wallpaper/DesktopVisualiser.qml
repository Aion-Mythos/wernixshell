// Bars along the bottom of the desktop that move with the music, drawn on the wallpaper layer. Runs cava only while
// something is playing and the option is on (Settings > Wallpaper & style).
import QtQuick
import Quickshell.Services.Mpris
import qs.components
import qs.config
import qs.services

Item {
    id: vis
    readonly property bool playing: Mpris.players.values.some(p => p.isPlaying)
    readonly property bool on: Settings.wallpaper.visualiser && playing
    anchors.fill: parent
    opacity: on ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.dur(400); easing.type: Theme.ease } }
    CavaFeed { id: feed; bars: 64; active: vis.on }

    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Theme.barBottom + 14 }
        spacing: 6
        Repeater {
            model: 64
            Rectangle {
                required property int index
                readonly property real level: feed.values[index] ?? 0
                width: 8; height: 6 + level * 140; radius: 4
                anchors.bottom: parent.bottom
                color: Qt.alpha(index % 2 === 0 ? Theme.accent : Theme.accent3, 0.5)
            }
        }
    }
}
