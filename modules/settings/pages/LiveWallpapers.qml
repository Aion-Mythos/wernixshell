// Live wallpapers (videos): pick one, play or pause, sound, speed, and when they should pause to save power.
import QtQuick
import Quickshell.Io
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Live wallpapers"

    // How much CPU the shell is using right now (a video decoding in software shows up here).
    property string cpu: "…"
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: cpuProbe.running = true }
    Process {
        id: cpuProbe
        command: ["sh", "-c", "ps -C qs -o %cpu= | awk '{s+=$1} END {printf \"%.0f\", s}'"]
        stdout: StdioCollector { onStreamFinished: page.cpu = text.trim() + "%" }
    }

    AddFiles { kind: "video" }
    // Test a video before using it.
    IconChip { icon: "science"; text: "Test a video"
               onClicked: Wallpapers.previewPath = Wallpapers.isVideo(Wallpapers.current) ? Wallpapers.current : (Wallpapers.videos[0] ?? "") }
    LivePreview { cpu: page.cpu }
    Label { visible: Wallpapers.videos.length === 0 && Wallpapers.previewPath === "" && !Wallpapers.isVideo(Wallpapers.current); width: parent.width; wrapMode: Text.Wrap; color: Theme.textDim; leftPadding: 8
            text: "Add a video to test it here." }

    SectionHeader { visible: Wallpapers.isVideo(Wallpapers.current); text: "Now playing" }
    RowGroup { visible: Wallpapers.isVideo(Wallpapers.current); LiveTransport {} }

    SectionHeader { text: "Playback" }
    RowGroup {
        ToggleRow {
            settingPath: "wallpaper.videoPaused"
            settingId: "live.play"
            text: "Play wallpaper"; subtext: "Off = paused."
            checked: !Settings.wallpaper.videoPaused
            onToggled: v => Settings.set("wallpaper", "videoPaused", !v)
        }
        ToggleRow {
            settingPath: "wallpaper.videoMuted"
            settingId: "live.sound"
            text: "Sound"
            checked: !Settings.wallpaper.videoMuted
            onToggled: v => Settings.set("wallpaper", "videoMuted", !v)
        }
        SliderRow {
            settingPath: "wallpaper.videoVolume"
            settingId: "live.volume"
            visible: !Settings.wallpaper.videoMuted
            icon: "volume_up"; label: "Volume"; valueLabel: Math.round(Settings.wallpaper.videoVolume * 100) + "%"
            value: Settings.wallpaper.videoVolume
            onMoved: v => Settings.set("wallpaper", "videoVolume", Math.round(v * 100) / 100)
        }
        SelectRow {
            settingPath: "wallpaper.videoSpeed"
            settingId: "live.speed"
            label: "Speed"
            options: [0.5, 0.75, 1, 1.5, 2].map(s => ({ value: s, label: s + "×" }))
            current: Settings.wallpaper.videoSpeed
            onPicked: v => Settings.set("wallpaper", "videoSpeed", v)
        }
    }

    SectionHeader { text: "Look" }
    RowGroup {
        SelectRow {
            settingPath: "wallpaper.videoFill"
            settingId: "live.fill"
            label: "Fit"; subtext: "Fill, fit, stretch."
            options: [{ value: "fill", label: "Fill (crop)" }, { value: "fit", label: "Fit (bars)" }, { value: "stretch", label: "Stretch" }]
            current: Settings.wallpaper.videoFill
            onPicked: v => Settings.set("wallpaper", "videoFill", v)
        }
        SliderRow {
            settingPath: "wallpaper.videoDim"
            settingId: "live.dim"
            icon: "brightness_6"; label: "Dim"; valueLabel: Math.round(Settings.wallpaper.videoDim / 0.7 * 100) + "%"
            value: Settings.wallpaper.videoDim; to: 0.7
            onMoved: v => Settings.set("wallpaper", "videoDim", Math.round(v * 100) / 100)
        }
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


    SectionHeader { text: Wallpapers.videos.length ? "Videos (" + Wallpapers.videos.length + ")" : "No videos in this folder yet" }
    WallpaperGrid { paths: Wallpapers.videos }
}
