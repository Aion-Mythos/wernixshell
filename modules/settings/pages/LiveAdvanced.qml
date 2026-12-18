// Live wallpapers > Advanced: the video playlist and when videos pause to save power.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import Quickshell.Io

PageBase {
    id: page
    title: "Advanced"

    // How much CPU the shell is using right now (a video decoding in software shows up here).
    property string cpu: "…"
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: cpuProbe.running = true }
    Process {
        id: cpuProbe
        command: ["sh", "-c", "ps -C qs -o %cpu= | awk '{s+=$1} END {printf \"%.0f\", s}'"]
        stdout: StdioCollector { onStreamFinished: page.cpu = text.trim() + "%" }
    }

    SectionHeader { text: "Playlist" }
    RowGroup {
        ToggleRow {
            settingPath: "wallpaper.videoPlaylist"
            settingId: "live.playlist"
            text: "Playlist"; subtext: "Next video automatically."
            checked: Settings.wallpaper.videoPlaylist
            onToggled: v => Settings.set("wallpaper", "videoPlaylist", v)
        }
        SelectRow {
            settingId: "live.next"
            settingPath: "wallpaper.videoPlaylistMinutes"
            visible: Settings.wallpaper.videoPlaylist
            label: "Next video every"
            options: [5, 15, 30, 60, 180].map(m => ({ value: m, label: m < 60 ? m + " minutes" : (m / 60) + (m === 60 ? " hour" : " hours") }))
            current: Settings.wallpaper.videoPlaylistMinutes
            onPicked: v => Settings.set("wallpaper", "videoPlaylistMinutes", v)
        }
    }

    SectionHeader { text: "Save power" }
    RowGroup {
        ToggleRow {
            settingPath: "wallpaper.videoPauseFullscreen"
            settingId: "live.fullscreen"
            text: "Pause when a window is fullscreen"; subtext: "Saves power."
            checked: Settings.wallpaper.videoPauseFullscreen
            onToggled: v => Settings.set("wallpaper", "videoPauseFullscreen", v)
        }
        ToggleRow {
            settingPath: "wallpaper.videoPauseBattery"
            settingId: "live.battery"
            text: "Pause on battery"; subtext: "Saves battery."
            checked: Settings.wallpaper.videoPauseBattery
            onToggled: v => Settings.set("wallpaper", "videoPauseBattery", v)
        }
        InfoRow {
            settingId: "live.cpu"
            label: "CPU and GPU use"
            subtext: "Smaller videos use less."
            value: Wallpapers.isVideo(Wallpapers.current) ? "Shell now: " + page.cpu : ""
        }
    }
}
