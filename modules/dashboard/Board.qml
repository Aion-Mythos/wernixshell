// The dashboard's board. Left: the time, as large as it goes, and what is next today. Right: the song, or the week's weather
// while there is none, or what you choose. Along the bottom: the computer in four figures. The time opens your day, the figures live graphs.
// Everything here is chosen in Settings > Dashboard, which shows this same item as a small picture.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

FocusScope {
    id: board
    property real bleed: 32                                           // the room around it, which the background fills as well
    readonly property bool roomy: height > 850
    property bool closer: false                                       // the figures were pressed: live graphs beside the time, until it closes
    readonly property string beside: closer ? "graphs" : Settings.dashboard.side !== "auto" ? Settings.dashboard.side : music ? "music" : "weather"
    readonly property real side: beside === "none" ? 0 : beside === "graphs" ? Math.min(760, width * 0.42) : Math.min(520, width * 0.32)          // the width of the right side
    readonly property int gap: roomy ? 48 : 16
    SystemClock { id: clock; precision: ["hexagons", "dial"].includes(Settings.dashboard.look) ? SystemClock.Seconds : SystemClock.Minutes }
    Song { id: track; wantLyrics: Settings.dashboard.lyrics && board.beside === "music" }
    readonly property bool music: (track.player?.trackTitle ?? "") !== ""

    Backdrop { anchors { fill: parent; margins: -board.bleed } cover: track.cover }

    Item {
        id: inner
        anchors { fill: parent; leftMargin: board.roomy ? 64 : 24; rightMargin: anchors.leftMargin; topMargin: board.roomy ? 56 : 24; bottomMargin: board.roomy ? 32 : 8 }

        UserBadge {
            id: userBadge
            visible: Settings.dashboard.user
            roomy: board.roomy
            anchors { left: parent.left; top: parent.top }
        }
        BigTime {
            id: now
            anchors { top: userBadge.visible ? userBadge.bottom : parent.top; topMargin: userBadge.visible ? (board.roomy ? 28 : 14) : 0 }
            look: Settings.dashboard.look; date: clock.date
            room: Qt.size(inner.width - board.side - 80, inner.height - (userBadge.visible ? userBadge.height + (board.roomy ? 28 : 14) : 0))
            opacity: day.hovered ? 0.85 : 1
            HoverHandler { id: day; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: TodayState.show(0) }
        }
        ComingUp { visible: Settings.dashboard.next; anchors { top: now.bottom; topMargin: board.gap; bottom: figures.top; bottomMargin: board.gap }
                   width: parent.width - board.side - 80; date: clock.date }

        Loader {
            anchors { right: parent.right; top: parent.top; bottom: figures.top; bottomMargin: board.gap }
            width: board.side
            focus: true
            sourceComponent: ({ music: playing, weather: week, graphs: graphs, programs: programs, apps: apps })[board.beside] ?? null
            Component { id: playing; BigSong { song: track } }
            Component { id: week; WeekAhead {} }
            Component { id: graphs; GraphGrid {} }
            Component { id: programs; BusyPrograms {} }
            Component { id: apps; AppTime {} }
        }
        Figures { id: figures; visible: Settings.dashboard.figures; anchors.bottom: parent.bottom; height: visible ? 76 : 0; width: parent.width; onPressed: board.closer = !board.closer }
    }
}
