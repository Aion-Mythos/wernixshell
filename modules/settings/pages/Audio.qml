// Audio: output + input volume and device, and a volume slider per app that is playing.
import QtQuick
import Quickshell.Services.Pipewire
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Audio"

    // Audio properties (volume, mute) only exist on nodes something is "tracking", so track them all.
    PwObjectTracker { objects: Pipewire.nodes.values }

    // Handy filtered lists, recomputed when nodes appear/disappear.
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)
    readonly property var apps: Pipewire.nodes.values.filter(n => n.audio && n.properties["media.class"] === "Stream/Output/Audio")
    function label(n) { return n.description || n.nickname || n.name; }
    // Drop-down options for a list of devices: the value is the device itself.
    function deviceOptions(nodes) { return nodes.map(n => ({ value: n, label: page.label(n) })); }

    SectionHeader { text: "Output" }
    RowGroup {
        SliderRow {
            settingId: "snd.output"
            visible: Pipewire.defaultAudioSink !== null
            icon: Pipewire.defaultAudioSink?.audio?.muted ? "volume_off" : "volume_up"; iconButton: true
            label: "Volume"
            to: 1.5; warnAbove: 1                  // the slider goes to 150%; above 100% is shown in the warning colour
            value: Pipewire.defaultAudioSink?.audio?.volume ?? 0
            valueLabel: Pipewire.defaultAudioSink?.audio?.muted ? "Muted" : Math.round((Pipewire.defaultAudioSink?.audio?.volume ?? 0) * 100) + "%"
            onMoved: v => { if (Pipewire.defaultAudioSink) Pipewire.defaultAudioSink.audio.volume = v; }
            onIconClicked: { if (Pipewire.defaultAudioSink) Pipewire.defaultAudioSink.audio.muted = !Pipewire.defaultAudioSink.audio.muted; }
        }
        SelectRow {
            settingId: "snd.outputDevice"
            label: "Output device"
            options: page.deviceOptions(page.sinks)
            current: Pipewire.defaultAudioSink
            onPicked: v => Pipewire.preferredDefaultAudioSink = v
        }
    }

    SectionHeader { text: "Input" }
    RowGroup {
        SliderRow {
            settingId: "snd.input"
            visible: Pipewire.defaultAudioSource !== null
            icon: Pipewire.defaultAudioSource?.audio?.muted ? "mic_off" : "mic"; iconButton: true
            label: "Microphone"
            value: Pipewire.defaultAudioSource?.audio?.volume ?? 0
            valueLabel: Pipewire.defaultAudioSource?.audio?.muted ? "Muted" : Math.round((Pipewire.defaultAudioSource?.audio?.volume ?? 0) * 100) + "%"
            onMoved: v => { if (Pipewire.defaultAudioSource) Pipewire.defaultAudioSource.audio.volume = v; }
            onIconClicked: { if (Pipewire.defaultAudioSource) Pipewire.defaultAudioSource.audio.muted = !Pipewire.defaultAudioSource.audio.muted; }
        }
        SelectRow {
            settingId: "snd.inputDevice"
            label: "Input device"
            options: page.deviceOptions(page.sources)
            current: Pipewire.defaultAudioSource
            onPicked: v => Pipewire.preferredDefaultAudioSource = v
        }
    }

    SectionHeader { text: "The shell" }
    RowGroup {
        NavRow { label: "Sounds"; subtext: "Drives, windows, switches and alerts"; value: Settings.sounds.on ? "On" : "Off"; page: "pages/Sounds.qml" }
    }

    SectionHeader { text: "App volumes" }
    RowGroup {
        InfoRow { visible: page.apps.length === 0; label: "No app is playing sound right now" }
        Repeater {
            model: page.apps
            SliderRow {
                required property var modelData
                required property int index
                settingId: index === 0 ? "snd.apps" : ""
                icon: modelData.audio.muted ? "volume_off" : "volume_up"; iconButton: true
                label: modelData.properties["application.name"] ?? page.label(modelData)
                value: modelData.audio.volume
                valueLabel: Math.round(modelData.audio.volume * 100) + "%"
                onMoved: v => modelData.audio.volume = v
                onIconClicked: modelData.audio.muted = !modelData.audio.muted
            }
        }
    }
}
