// Display: screen brightness (brightnessctl), the night light (services/NightLight) and the resolution, refresh rate and scale of each monitor (services/Displays).
import QtQuick
import Quickshell.Io
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/Monitors.js" as Monitors

PageBase {
    id: page
    title: "Display"

    property real brightness: 1            // 0..1
    property bool hasBacklight: true
    Component.onCompleted: NightLight.check()     // hyprsunset may have been installed since the shell started

    // `brightnessctl -m` prints one machine-readable line: name,class,value,percent,max
    Process {
        id: read
        command: ["brightnessctl", "-m", "-c", "backlight"]   // only real screen backlights, not keyboard LEDs
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",");
                if (f.length >= 5) page.brightness = parseInt(f[3]) / 100;
                else page.hasBacklight = false;
            }
        }
        onExited: code => { if (code !== 0) page.hasBacklight = false; }   // no backlight device (desktops, VMs)
    }
    Process { id: write }                   // runs `brightnessctl set N%`
    function setBrightness(v) {
        brightness = Math.max(0.05, v);     // never below 5%: a black screen is hard to recover from
        write.command = ["brightnessctl", "-c", "backlight", "set", Math.round(brightness * 100) + "%"];
        write.running = true;
    }

    SectionHeader { text: "Brightness" }
    RowGroup {
        SliderRow {
            settingId: "disp.brightness"
            visible: page.hasBacklight
            icon: "brightness_6"; label: "Screen brightness"
            value: page.brightness
            valueLabel: Math.round(page.brightness * 100) + "%"
            onMoved: v => page.setBrightness(v)
        }
        InfoRow { visible: !page.hasBacklight; label: "Screen brightness"; subtext: "No adjustable backlight found." }
    }

    SectionHeader { text: "Night light" }
    RowGroup {
        InfoRow { visible: !NightLight.available; label: "Night light"; subtext: "Install the hyprsunset package to use it." }
        ToggleRow {
            settingId: "disp.nightLight"
            visible: NightLight.available
            text: "Night light"
            subtext: Settings.nightLight.mode === "manual" ? "Warmer colours on the screen." : "Switching it here lasts until the next scheduled change."
            checked: NightLight.on
            onToggled: v => NightLight.set(v)
        }
        SelectRow {
            settingId: "disp.nightMode"
            settingPath: "nightLight.mode"
            visible: NightLight.available
            label: "Turn on"
            subtext: NightLight.noPlace ? "Your place is not known yet, so it stays off." : "By hand, by hours or by the sun."
            options: [{ value: "manual", label: "Manual" }, { value: "time", label: "By time" },
                      { value: "sunset", label: "Sunset to sunrise" }]
            current: Settings.nightLight.mode
            onPicked: v => Settings.set("nightLight", "mode", v)
        }
        TextFieldRow {
            settingId: "disp.nightFrom"
            settingPath: "nightLight.from"
            visible: NightLight.available && Settings.nightLight.mode === "time"
            label: "From"; subtext: "e.g. 20:00"
            text: Settings.nightLight.from
            onAccepted: t => { if (/^\d{1,2}:\d{2}$/.test(t)) Settings.set("nightLight", "from", t); }
        }
        TextFieldRow {
            settingId: "disp.nightUntil"
            settingPath: "nightLight.until"
            visible: NightLight.available && Settings.nightLight.mode === "time"
            label: "Until"; subtext: "e.g. 07:00"
            text: Settings.nightLight.until
            onAccepted: t => { if (/^\d{1,2}:\d{2}$/.test(t)) Settings.set("nightLight", "until", t); }
        }
        SliderRow {      // further right is warmer, so fewer kelvin
            settingId: "disp.nightWarmth"
            settingPath: "nightLight.temperature"
            visible: NightLight.available
            label: "Warmth"
            to: NightLight.coolest - NightLight.warmest
            value: NightLight.coolest - NightLight.temperature
            valueLabel: NightLight.temperature + " K"
            onMoved: v => Settings.set("nightLight", "temperature", NightLight.coolest - Math.round(v / 50) * 50)
        }
    }

    Repeater {
        model: Displays.monitors
        Column {
            id: monitor
            required property var modelData
            required property int index
            readonly property string name: modelData.name
            readonly property string mode: Monitors.currentMode(modelData)
            readonly property var scales: Monitors.scales(modelData.width, modelData.height)
            readonly property real scaling: Monitors.nearestScale(scales, modelData.scale)
            width: parent?.width ?? 400
            spacing: 8

            SectionHeader { text: "Monitor " + monitor.name }
            RowGroup {
                ActionRow {
                    visible: Displays.trial?.name === monitor.name
                    label: "Keep these settings?"
                    subtext: "Going back in " + Displays.secondsLeft + " s"
                    buttonText: "Keep"; accent: true
                    onActivated: Displays.keep()
                }
                SelectRow {
                    settingId: monitor.index === 0 ? "disp.resolution" : ""
                    label: "Resolution"; subtext: "Size and refresh rate"
                    options: Monitors.modes(monitor.modelData).map(m => ({ value: m, label: Monitors.modeLabel(m) }))
                    current: monitor.mode
                    onPicked: v => Displays.change(monitor.modelData, v, Monitors.nearestScale(Monitors.scalesFor(v), monitor.scaling))
                }
                SelectRow {
                    settingId: monitor.index === 0 ? "disp.scale" : ""
                    label: "Scale"; subtext: "How large text and windows are"
                    options: monitor.scales.map(s => ({ value: s, label: Math.round(s * 100) + "%" }))
                    current: monitor.scaling
                    onPicked: v => Displays.change(monitor.modelData, monitor.mode, v)
                }
                ActionRow {
                    visible: Displays.saved(monitor.name) !== undefined
                    label: "Use the Hyprland config"; subtext: "Forget the choices made here for this monitor"
                    buttonText: "Reset"
                    onActivated: Displays.forget(monitor.name)
                }
            }
        }
    }
}
