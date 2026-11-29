// The Dash tab: a set of widget tiles, each in its own tone: weather and you on top, the time, calendar and rings
// below, and the Wernix mark and the music player down the right side.
import QtQuick
import qs.modules.popouts
import qs.services

Item {
    implicitWidth: 780; implicitHeight: 480
    WeatherTile { x: 0; y: 0; width: 214; height: 140 }
    UserTile { x: 226; y: 0; width: 322; height: 140 }
    TimeTile { x: 0; y: 152; width: 96; height: 328; pad: 8 }
    Tile { x: 108; y: 152; width: 304; height: 328; pad: 12; CalendarPopout { width: parent.width } }
    RingsTile { x: 424; y: 152; width: 124; height: 328; pad: 8 }
    LogoTile { x: 560; y: 0; width: 220; height: 128 }            // the Wernix mark; its rings turn with the music
    MediaCard { x: 560; y: 140; width: 220; height: 340 }
}
