// Display: screen brightness (brightnessctl) and the resolution, refresh rate and scale of each monitor (services/Displays).
import QtQuick
import Quickshell.Io
import qs.components
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/Monitors.js" as Monitors

PageBase {
    id: page
    title: "Display"

    property real brightness: 1            // 0..1
    property bool hasBacklight: true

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
