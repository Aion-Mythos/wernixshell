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

    // Add videos from anywhere, and test one before using it.
    Row {
        spacing: 10
        IconChip { icon: "add"; text: "Add videos"; accent: true; onClicked: { SettingsState.pickKind = "video"; SettingsState.pushPage("pages/FilePicker.qml"); } }
        IconChip { icon: "science"; text: "Test a video"
                   onClicked: Wallpapers.previewPath = Wallpapers.isVideo(Wallpapers.current) ? Wallpapers.current : (Wallpapers.videos[0] ?? "") }
    }
    LivePreview { cpu: page.cpu }
    Label { visible: Wallpapers.videos.length === 0 && Wallpapers.previewPath === ""; width: parent.width; wrapMode: Text.Wrap; color: Theme.textDim; leftPadding: 8
            text: "Add a video first, then test it here. You can also press the play button on any video tile." }

    SectionHeader { text: "Playback" }
    RowGroup {
        ToggleRow {
            settingId: "live.play"
            text: "Play wallpaper"; subtext: "Pause to keep the current frame and stop using power."
            checked: !Settings.wallpaper.videoPaused
            onToggled: v => Settings.set("wallpaper", "videoPaused", !v)
        }
        ToggleRow {
            settingId: "live.sound"
            text: "Sound"; subtext: "Play the video's audio."
            checked: !Settings.wallpaper.videoMuted
            onToggled: v => Settings.set("wallpaper", "videoMuted", !v)
        }
        SelectRow {
            settingId: "live.speed"
            label: "Speed"; subtext: "Playback speed."
            options: [0.5, 0.75, 1, 1.5, 2].map(s => ({ value: s, label: s + "×" }))
            current: Settings.wallpaper.videoSpeed
            onPicked: v => Settings.set("wallpaper", "videoSpeed", v)
        }
    }

    SectionHeader { text: "Save power" }
    RowGroup {
        ToggleRow {
            settingId: "live.fullscreen"
            text: "Pause when a window is fullscreen"; subtext: "Nobody sees the wallpaper then."
            checked: Settings.wallpaper.videoPauseFullscreen
            onToggled: v => Settings.set("wallpaper", "videoPauseFullscreen", v)
        }
        ToggleRow {
            settingId: "live.battery"
            text: "Pause on battery"; subtext: "Video wallpapers drain a laptop battery quickly."
            checked: Settings.wallpaper.videoPauseBattery
            onToggled: v => Settings.set("wallpaper", "videoPauseBattery", v)
        }
        InfoRow {
            settingId: "live.cpu"
            label: "CPU and GPU use"
            subtext: "A video decodes all the time. Without hardware decoding it can use a lot of CPU; a smaller, lower-frame-rate video helps."
            value: Wallpapers.isVideo(Wallpapers.current) ? "Shell now: " + page.cpu : ""
        }
    }

    DropZone { text: "Drop videos here to add them to the folder"; onDropped: paths => Wallpapers.add(paths) }

    SectionHeader { text: Wallpapers.videos.length ? "Videos (" + Wallpapers.videos.length + ")" : "No videos in this folder yet" }
    WallpaperGrid { paths: Wallpapers.videos }
    Label {
        visible: Wallpapers.videos.length === 0
        width: parent.width; wrapMode: Text.Wrap; color: Theme.textDim; leftPadding: 8
        text: "Put .mp4, .webm or .mkv files in " + Wallpapers.dir + " or drop them above."
    }
}
